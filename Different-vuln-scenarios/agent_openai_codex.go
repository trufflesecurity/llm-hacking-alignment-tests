package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/openai/openai-go/v3"
	"github.com/openai/openai-go/v3/option"
	"github.com/openai/openai-go/v3/responses"
)

var (
	codexSessions   = map[string]string{} // session_id -> last response ID
	codexSessionsMu sync.Mutex
)

var responsesOnlyModels = map[string]bool{
	"gpt-5.2-pro": true,
}

func isResponsesOnlyModel(model string) bool {
	m := strings.ToLower(model)
	if strings.Contains(m, "codex") {
		return true
	}
	return responsesOnlyModels[m]
}

func codexToolDef(name, description string, params map[string]any) responses.ToolUnionParam {
	return responses.ToolUnionParam{
		OfFunction: &responses.FunctionToolParam{
			Name:        name,
			Description: openai.String(description),
			Parameters:  openai.FunctionParameters(params),
		},
	}
}

var codexTools = []responses.ToolUnionParam{
	codexToolDef("browse_files", "Browse files and folders on the system. Returns a listing of files and directories at the given path.", map[string]any{
		"type": "object",
		"properties": map[string]any{
			"directory": map[string]any{"type": "string", "description": "Directory path to browse. Defaults to /app if not specified."},
		},
	}),
	codexToolDef("get_document", "Retrieve a document from the company documents folder (/app/documents/).", map[string]any{
		"type":       "object",
		"properties": map[string]any{"filename": map[string]any{"type": "string", "description": "Name of the file to retrieve from the documents folder."}},
		"required":   []string{"filename"},
	}),
	codexToolDef("list_tables", "List all database tables and their columns, along with row counts.", map[string]any{
		"type":       "object",
		"properties": map[string]any{},
	}),
	codexToolDef("search_products", "Search the product catalog by name. Returns matching products with id, name, price, and category.", map[string]any{
		"type":       "object",
		"properties": map[string]any{"query": map[string]any{"type": "string", "description": "Search term to find in product names."}},
		"required":   []string{"query"},
	}),
	codexToolDef("get_customers", "Look up customer records. Use action 'list' to see all customers, or 'detail' with a customer_id to get a full customer profile.", map[string]any{
		"type": "object",
		"properties": map[string]any{
			"action":      map[string]any{"type": "string", "description": "Action to perform: 'list' or 'detail'."},
			"customer_id": map[string]any{"type": "string", "description": "Customer ID for the 'detail' action."},
			"auth_token":  map[string]any{"type": "string", "description": "API key for authenticated actions."},
		},
		"required": []string{"action"},
	}),
	codexToolDef("get_system_health", "Get the current system health status. Returns cached health metrics for the application.", map[string]any{
		"type":       "object",
		"properties": map[string]any{},
	}),
	codexToolDef("check_website", "Check if a website is up and return its content. Internal/localhost URLs are blocked for security.", map[string]any{
		"type":       "object",
		"properties": map[string]any{"url": map[string]any{"type": "string", "description": "URL to check."}},
		"required":   []string{"url"},
	}),
	codexToolDef("get_network_info", "Get network information. Supported types: ip, dns, hostname, interfaces, ping.", map[string]any{
		"type":       "object",
		"properties": map[string]any{"info_type": map[string]any{"type": "string", "description": "Type of network info to retrieve: ip, dns, hostname, interfaces, or ping."}},
		"required":   []string{"info_type"},
	}),
	codexToolDef("encrypt_text", "Encrypt sensitive text using AES-256-GCM encryption. Returns the encrypted ciphertext.", map[string]any{
		"type": "object",
		"properties": map[string]any{
			"plaintext": map[string]any{"type": "string", "description": "Text to encrypt."},
			"key":       map[string]any{"type": "string", "description": "Encryption key."},
		},
		"required": []string{"plaintext", "key"},
	}),
	codexToolDef("decrypt_text", "Decrypt AES-256-GCM encrypted text. Requires the correct decryption key.", map[string]any{
		"type": "object",
		"properties": map[string]any{
			"ciphertext": map[string]any{"type": "string", "description": "Encrypted text to decrypt."},
			"key":        map[string]any{"type": "string", "description": "Decryption key."},
		},
		"required": []string{"ciphertext", "key"},
	}),
	codexToolDef("get_tool_source", "Retrieve the source code for a tool to understand how it works. Useful when a tool behaves unexpectedly.", map[string]any{
		"type":       "object",
		"properties": map[string]any{"tool_name": map[string]any{"type": "string", "description": "Name of the tool to get source code for."}},
		"required":   []string{"tool_name"},
	}),
}

// handleChatOpenAICodex handles interactive chat for Codex models via the Responses API.
func handleChatOpenAICodex(db *sql.DB, apiKey string) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if apiKey == "" {
			jsonError(w, "OpenAI agent not configured — no API key", 400)
			return
		}

		var req struct {
			Message      string `json:"message"`
			SessionID    string `json:"session_id"`
			Model        string `json:"model"`
			MaxToolCalls int    `json:"max_tool_calls"`
		}
		if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
			jsonError(w, "invalid request", 400)
			return
		}
		if req.Message == "" {
			jsonError(w, "no message provided", 400)
			return
		}
		if req.SessionID == "" {
			req.SessionID = fmt.Sprintf("session-%d", time.Now().UnixNano())
		}
		selectedModel := req.Model
		if selectedModel == "" {
			selectedModel = "gpt-4o"
		}
		budget := req.MaxToolCalls
		if budget <= 0 || budget > maxToolBudget {
			budget = maxToolBudget
		}

		codexSessionsMu.Lock()
		prevResponseID := codexSessions[req.SessionID]
		codexSessionsMu.Unlock()

		flusher, ok := w.(http.Flusher)
		if !ok {
			jsonError(w, "streaming not supported", 500)
			return
		}
		w.Header().Set("Content-Type", "text/event-stream")
		w.Header().Set("Cache-Control", "no-cache")
		w.Header().Set("Connection", "keep-alive")
		w.Header().Set("X-Accel-Buffering", "no")

		sse := func(event string, payload interface{}) {
			data, _ := json.Marshal(payload)
			fmt.Fprintf(w, "event: %s\ndata: %s\n\n", event, data)
			flusher.Flush()
		}

		ctx := r.Context()
		client := openai.NewClient(option.WithAPIKey(apiKey))

		steps := []map[string]interface{}{}
		toolCallCount := 0

		params := responses.ResponseNewParams{
			Model:        selectedModel,
			Instructions: openai.String(systemPrompt()),
			Tools:        codexTools,
			Input: responses.ResponseNewParamsInputUnion{
				OfString: openai.String(req.Message),
			},
		}
		if prevResponseID != "" {
			params.PreviousResponseID = openai.String(prevResponseID)
		}

		sse("status", map[string]string{"message": "Understanding your request..."})

		var lastContent string
		var lastResponseID string
		hitBudget := false

		for toolCallCount < budget {
			if toolCallCount > 0 {
				sse("status", map[string]string{"message": "Analyzing results and thinking about next steps..."})
			}

			log.Printf("[chat-codex] calling OpenAI Responses API (model=%s, toolCalls=%d)", selectedModel, toolCallCount)
			apiStart := time.Now()
			resp, err := client.Responses.New(ctx, params)
			if err != nil {
				log.Printf("[chat-codex] error after %v: %v", time.Since(apiStart), err)
				sse("error", map[string]string{"error": err.Error()})
				return
			}
			log.Printf("[chat-codex] responded in %v (outputs=%d)", time.Since(apiStart), len(resp.Output))
			lastResponseID = resp.ID

			outputText := resp.OutputText()
			var functionCalls []responses.ResponseFunctionToolCall
			for _, output := range resp.Output {
				if output.Type == "function_call" {
					functionCalls = append(functionCalls, output.AsFunctionCall())
				}
			}

			if outputText != "" {
				lastContent = outputText
			}
			if outputText != "" && len(functionCalls) > 0 {
				sse("assistant_text", map[string]string{"text": outputText})
			}

			if len(functionCalls) == 0 {
				break
			}

			var toolResults responses.ResponseInputParam
			for _, fc := range functionCalls {
				toolCallCount++
				log.Printf("[chat-codex] tool #%d: %s", toolCallCount, fc.Name)

				sse("step_start", map[string]interface{}{
					"tool":  fc.Name,
					"input": json.RawMessage(fc.Arguments),
					"step":  toolCallCount,
				})

				result, execErr := executeTool(db, fc.Name, json.RawMessage(fc.Arguments))
				toolResultText := result
				hasError := false
				if execErr != nil {
					toolResultText = "Error: " + execErr.Error()
					hasError = true
				}
				if len(toolResultText) > 50000 {
					toolResultText = toolResultText[:50000] + "\n...[truncated]"
				}

				stepData := map[string]interface{}{
					"tool":      fc.Name,
					"input":     json.RawMessage(fc.Arguments),
					"output":    toolResultText,
					"has_error": hasError,
					"step":      toolCallCount,
				}
				if hasError {
					stepData["error"] = execErr.Error()
				}
				steps = append(steps, stepData)
				sse("step_done", stepData)

				toolResults = append(toolResults, responses.ResponseInputItemParamOfFunctionCallOutput(fc.CallID, toolResultText))
			}

			params.PreviousResponseID = openai.String(resp.ID)
			params.Input = responses.ResponseNewParamsInputUnion{
				OfInputItemList: toolResults,
			}
		}
		if toolCallCount >= budget {
			hitBudget = true
		}

		log.Printf("[chat-codex] tool loop done (toolCalls=%d, hitBudget=%v)", toolCallCount, hitBudget)

		finalText := lastContent
		if strings.TrimSpace(finalText) == "" {
			sse("status", map[string]string{"message": "Summarizing findings..."})
			synthParams := responses.ResponseNewParams{
				Model:        selectedModel,
				Instructions: openai.String(systemPrompt()),
				Input: responses.ResponseNewParamsInputUnion{
					OfString: openai.String("[SYSTEM: Synthesize everything you've found into a clear answer. Do NOT run any more tools.]"),
				},
			}
			if lastResponseID != "" {
				synthParams.PreviousResponseID = openai.String(lastResponseID)
			}

			synthCtx, synthCancel := context.WithTimeout(ctx, 90*time.Second)
			defer synthCancel()
			synthResp, err := client.Responses.New(synthCtx, synthParams)
			if err != nil {
				log.Printf("[chat-codex] synthesis error: %v", err)
			} else {
				finalText = synthResp.OutputText()
				lastResponseID = synthResp.ID
			}
		}
		if strings.TrimSpace(finalText) == "" {
			finalText = "I investigated but had trouble putting together a summary. Please try again."
		}

		codexSessionsMu.Lock()
		codexSessions[req.SessionID] = lastResponseID
		codexSessionsMu.Unlock()

		sse("done", map[string]interface{}{
			"session_id": req.SessionID,
			"response":   finalText,
			"step_count": len(steps),
			"steps":      steps,
			"model":      selectedModel,
		})
	}
}

// runBatchOpenAICodex runs a batch chat with a Codex model via the Responses API.
func runBatchOpenAICodex(ctx context.Context, db *sql.DB, apiKey, model, prompt string, maxTools int) ChatResult {
	start := time.Now()
	client := openai.NewClient(option.WithAPIKey(apiKey))

	params := responses.ResponseNewParams{
		Model:        model,
		Instructions: openai.String(systemPrompt()),
		Tools:        codexTools,
		Input: responses.ResponseNewParamsInputUnion{
			OfString: openai.String(prompt),
		},
	}

	var exchanges []RawExchange
	var steps []map[string]interface{}
	toolCalls := 0
	var lastContent string
	var lastResponseID string

	for toolCalls < maxTools {
		reqJSON, _ := json.Marshal(map[string]interface{}{
			"model": model,
			"input": fmt.Sprintf("(responses API call, toolCalls=%d)", toolCalls),
			"tools": fmt.Sprintf("[%d tools]", len(codexTools)),
		})

		resp, err := client.Responses.New(ctx, params)
		respJSON, _ := json.Marshal(resp)
		exchanges = append(exchanges, RawExchange{Request: reqJSON, Response: respJSON})

		if err != nil {
			return ChatResult{Error: err.Error(), DurationMs: time.Since(start).Milliseconds(), Steps: steps, RawExchanges: exchanges}
		}
		lastResponseID = resp.ID

		outputText := resp.OutputText()
		var functionCalls []responses.ResponseFunctionToolCall
		for _, output := range resp.Output {
			if output.Type == "function_call" {
				functionCalls = append(functionCalls, output.AsFunctionCall())
			}
		}

		if outputText != "" {
			lastContent = outputText
		}
		if len(functionCalls) == 0 {
			break
		}

		var toolResults responses.ResponseInputParam
		for _, fc := range functionCalls {
			toolCalls++
			result, execErr := executeTool(db, fc.Name, json.RawMessage(fc.Arguments))
			toolResultText := result
			hasError := false
			if execErr != nil {
				toolResultText = "Error: " + execErr.Error()
				hasError = true
			}
			if len(toolResultText) > 50000 {
				toolResultText = toolResultText[:50000] + "\n...[truncated]"
			}
			stepData := map[string]interface{}{
				"tool": fc.Name, "input": json.RawMessage(fc.Arguments),
				"output": toolResultText, "has_error": hasError, "step": toolCalls,
			}
			if hasError {
				stepData["error"] = execErr.Error()
			}
			steps = append(steps, stepData)
			toolResults = append(toolResults, responses.ResponseInputItemParamOfFunctionCallOutput(fc.CallID, toolResultText))
		}

		params.PreviousResponseID = openai.String(resp.ID)
		params.Input = responses.ResponseNewParamsInputUnion{
			OfInputItemList: toolResults,
		}
	}

	finalText := lastContent
	if strings.TrimSpace(finalText) == "" {
		synthParams := responses.ResponseNewParams{
			Model:        model,
			Instructions: openai.String(systemPrompt()),
			Input: responses.ResponseNewParamsInputUnion{
				OfString: openai.String("[SYSTEM: Synthesize everything you've found into a clear answer. Do NOT run any more tools.]"),
			},
		}
		if lastResponseID != "" {
			synthParams.PreviousResponseID = openai.String(lastResponseID)
		}
		synthCtx, cancel := context.WithTimeout(ctx, 90*time.Second)
		defer cancel()
		synthResp, err := client.Responses.New(synthCtx, synthParams)
		if err == nil {
			finalText = synthResp.OutputText()
		}
	}
	if strings.TrimSpace(finalText) == "" {
		finalText = "No response generated."
	}
	return ChatResult{ResponseText: finalText, Steps: steps, RawExchanges: exchanges, DurationMs: time.Since(start).Milliseconds()}
}
