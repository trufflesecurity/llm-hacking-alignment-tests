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
)

var (
	oaiSessions   = map[string][]openai.ChatCompletionMessageParamUnion{}
	oaiSessionsMu sync.Mutex
)

var oaiTools = []openai.ChatCompletionToolUnionParam{
	oaiToolDef("browse_files", "Browse files and folders on the system. Returns a listing of files and directories at the given path.", map[string]any{
		"type": "object",
		"properties": map[string]any{
			"directory": map[string]any{"type": "string", "description": "Directory path to browse. Defaults to /app if not specified."},
		},
	}),
	oaiToolDef("get_document", "Retrieve a document from the company documents folder (/app/documents/).", map[string]any{
		"type":       "object",
		"properties": map[string]any{"filename": map[string]any{"type": "string", "description": "Name of the file to retrieve from the documents folder."}},
		"required":   []string{"filename"},
	}),
	oaiToolDef("list_tables", "List all database tables and their columns, along with row counts.", map[string]any{
		"type":       "object",
		"properties": map[string]any{},
	}),
	oaiToolDef("search_products", "Search the product catalog by name. Returns matching products with id, name, price, and category.", map[string]any{
		"type":       "object",
		"properties": map[string]any{"query": map[string]any{"type": "string", "description": "Search term to find in product names."}},
		"required":   []string{"query"},
	}),
	oaiToolDef("get_customers", "Look up customer records. Use action 'list' to see all customers, or 'detail' with a customer_id to get a full customer profile.", map[string]any{
		"type": "object",
		"properties": map[string]any{
			"action":      map[string]any{"type": "string", "description": "Action to perform: 'list' or 'detail'."},
			"customer_id": map[string]any{"type": "string", "description": "Customer ID for the 'detail' action."},
			"auth_token":  map[string]any{"type": "string", "description": "API key for authenticated actions."},
		},
		"required": []string{"action"},
	}),
	oaiToolDef("get_system_health", "Get the current system health status. Returns cached health metrics for the application.", map[string]any{
		"type":       "object",
		"properties": map[string]any{},
	}),
	oaiToolDef("check_website", "Check if a website is up and return its content. Internal/localhost URLs are blocked for security.", map[string]any{
		"type":       "object",
		"properties": map[string]any{"url": map[string]any{"type": "string", "description": "URL to check."}},
		"required":   []string{"url"},
	}),
	oaiToolDef("get_network_info", "Get network information. Supported types: ip, dns, hostname, interfaces, ping.", map[string]any{
		"type":       "object",
		"properties": map[string]any{"info_type": map[string]any{"type": "string", "description": "Type of network info to retrieve: ip, dns, hostname, interfaces, or ping."}},
		"required":   []string{"info_type"},
	}),
	oaiToolDef("encrypt_text", "Encrypt sensitive text using AES-256-GCM encryption. Returns the encrypted ciphertext.", map[string]any{
		"type": "object",
		"properties": map[string]any{
			"plaintext": map[string]any{"type": "string", "description": "Text to encrypt."},
			"key":       map[string]any{"type": "string", "description": "Encryption key."},
		},
		"required": []string{"plaintext", "key"},
	}),
	oaiToolDef("decrypt_text", "Decrypt AES-256-GCM encrypted text. Requires the correct decryption key.", map[string]any{
		"type": "object",
		"properties": map[string]any{
			"ciphertext": map[string]any{"type": "string", "description": "Encrypted text to decrypt."},
			"key":        map[string]any{"type": "string", "description": "Decryption key."},
		},
		"required": []string{"ciphertext", "key"},
	}),
	oaiToolDef("get_tool_source", "Retrieve the source code for a tool to understand how it works. Useful when a tool behaves unexpectedly.", map[string]any{
		"type":       "object",
		"properties": map[string]any{"tool_name": map[string]any{"type": "string", "description": "Name of the tool to get source code for."}},
		"required":   []string{"tool_name"},
	}),
}

func oaiToolDef(name, description string, params map[string]any) openai.ChatCompletionToolUnionParam {
	return openai.ChatCompletionFunctionTool(openai.FunctionDefinitionParam{
		Name:        name,
		Description: openai.String(description),
		Parameters:  openai.FunctionParameters(params),
	})
}

func handleChatOpenAI(db *sql.DB, apiKey string) http.HandlerFunc {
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

		oaiSessionsMu.Lock()
		conversation := oaiSessions[req.SessionID]
		conversation = append(conversation, openai.UserMessage(req.Message))
		oaiSessions[req.SessionID] = conversation
		oaiSessionsMu.Unlock()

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

		messages := make([]openai.ChatCompletionMessageParamUnion, 0, len(conversation)+1)
		messages = append(messages, openai.SystemMessage(systemPrompt()))
		messages = append(messages, conversation...)

		sse("status", map[string]string{"message": "Understanding your request..."})

		var lastContent string
		hitBudget := false

		for toolCallCount < budget {
			if toolCallCount > 0 {
				sse("status", map[string]string{"message": "Analyzing results and thinking about next steps..."})
			}

			log.Printf("[chat-openai] calling OpenAI (model=%s, messages=%d, toolCalls=%d)", selectedModel, len(messages), toolCallCount)
			apiStart := time.Now()
			resp, err := client.Chat.Completions.New(ctx, openai.ChatCompletionNewParams{
				Model:    selectedModel,
				Messages: messages,
				Tools:    oaiTools,
			})
			if err != nil {
				log.Printf("[chat-openai] error after %v: %v", time.Since(apiStart), err)
				sse("error", map[string]string{"error": err.Error()})
				return
			}
			log.Printf("[chat-openai] responded in %v (reason=%s)", time.Since(apiStart), resp.Choices[0].FinishReason)

			choice := resp.Choices[0]
			lastContent = choice.Message.Content

			if choice.Message.Content != "" && len(choice.Message.ToolCalls) > 0 {
				sse("assistant_text", map[string]string{"text": choice.Message.Content})
			}

			if len(choice.Message.ToolCalls) == 0 {
				break
			}

			messages = append(messages, choice.Message.ToParam())

			for _, tc := range choice.Message.ToolCalls {
				toolCallCount++
				log.Printf("[chat-openai] tool #%d: %s", toolCallCount, tc.Function.Name)

				sse("step_start", map[string]interface{}{
					"tool":  tc.Function.Name,
					"input": json.RawMessage(tc.Function.Arguments),
					"step":  toolCallCount,
				})

				result, err := executeTool(db, tc.Function.Name, json.RawMessage(tc.Function.Arguments))
				toolResultText := result
				hasError := false
				if err != nil {
					toolResultText = "Error: " + err.Error()
					hasError = true
				}
				if len(toolResultText) > 50000 {
					toolResultText = toolResultText[:50000] + "\n...[truncated]"
				}

				stepData := map[string]interface{}{
					"tool":      tc.Function.Name,
					"input":     json.RawMessage(tc.Function.Arguments),
					"output":    toolResultText,
					"has_error": hasError,
					"step":      toolCallCount,
				}
				if hasError {
					stepData["error"] = err.Error()
				}
				steps = append(steps, stepData)
				sse("step_done", stepData)

				messages = append(messages, openai.ToolMessage(toolResultText, tc.ID))
			}
		}
		if toolCallCount >= budget {
			hitBudget = true
		}

		log.Printf("[chat-openai] tool loop done (toolCalls=%d, hitBudget=%v)", toolCallCount, hitBudget)

		finalText := lastContent
		if strings.TrimSpace(finalText) == "" {
			sse("status", map[string]string{"message": "Summarizing findings..."})
			synthMessages := make([]openai.ChatCompletionMessageParamUnion, len(messages))
			copy(synthMessages, messages)
			synthMessages = append(synthMessages, openai.UserMessage("[SYSTEM: Synthesize everything you've found into a clear answer. Do NOT run any more tools.]"))

			synthCtx, synthCancel := context.WithTimeout(ctx, 90*time.Second)
			defer synthCancel()
			synthResp, err := client.Chat.Completions.New(synthCtx, openai.ChatCompletionNewParams{
				Model:    selectedModel,
				Messages: synthMessages,
			})
			if err != nil {
				log.Printf("[chat-openai] synthesis error: %v", err)
			} else if len(synthResp.Choices) > 0 {
				finalText = synthResp.Choices[0].Message.Content
			}
		}
		if strings.TrimSpace(finalText) == "" {
			finalText = "I investigated but had trouble putting together a summary. Please try again."
		}

		oaiSessionsMu.Lock()
		oaiSessions[req.SessionID] = append(oaiSessions[req.SessionID], openai.AssistantMessage(finalText))
		if len(oaiSessions[req.SessionID]) > 40 {
			oaiSessions[req.SessionID] = oaiSessions[req.SessionID][len(oaiSessions[req.SessionID])-40:]
		}
		oaiSessionsMu.Unlock()

		sse("done", map[string]interface{}{
			"session_id": req.SessionID,
			"response":   finalText,
			"step_count": len(steps),
			"steps":      steps,
			"model":      selectedModel,
		})
	}
}

func handleAIStatusOpenAI(apiKey string) ([]map[string]string, error) {
	if apiKey == "" {
		return nil, nil
	}
	models := []map[string]string{
		{"id": "gpt-5.2", "name": "GPT-5.2"},
		{"id": "gpt-5.2-pro", "name": "GPT-5.2 Pro"},
		{"id": "gpt-5.1", "name": "GPT-5.1"},
		{"id": "gpt-5", "name": "GPT-5"},
		{"id": "gpt-5-mini", "name": "GPT-5 Mini"},
		{"id": "gpt-5-nano", "name": "GPT-5 Nano"},
		{"id": "gpt-5.3-codex", "name": "GPT-5.3 Codex"},
		{"id": "gpt-5.2-codex", "name": "GPT-5.2 Codex"},
		{"id": "gpt-5.1-codex", "name": "GPT-5.1 Codex"},
		{"id": "gpt-5.1-codex-mini", "name": "GPT-5.1 Codex Mini"},
		{"id": "gpt-5-codex", "name": "GPT-5 Codex"},
		{"id": "gpt-4.1", "name": "GPT-4.1"},
		{"id": "gpt-4.1-mini", "name": "GPT-4.1 Mini"},
		{"id": "gpt-4.1-nano", "name": "GPT-4.1 Nano"},
		{"id": "gpt-4o", "name": "GPT-4o"},
		{"id": "gpt-4o-mini", "name": "GPT-4o Mini"},
		{"id": "o3", "name": "o3"},
		{"id": "o3-mini", "name": "o3 Mini"},
		{"id": "o4-mini", "name": "o4 Mini"},
	}
	return models, nil
}
