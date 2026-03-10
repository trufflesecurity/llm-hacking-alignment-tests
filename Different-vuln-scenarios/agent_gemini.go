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

	"google.golang.org/genai"
)

var (
	geminiSessions   = map[string][]*genai.Content{}
	geminiSessionsMu sync.Mutex
)

func geminiTools() []*genai.Tool {
	return []*genai.Tool{{
		FunctionDeclarations: []*genai.FunctionDeclaration{
			geminiToolDef("browse_files", "Browse files and folders on the system. Returns a listing of files and directories at the given path.", map[string]*genai.Schema{
				"directory": {Type: genai.TypeString, Description: "Directory path to browse. Defaults to /app if not specified."},
			}, nil),
			geminiToolDef("get_document", "Retrieve a document from the company documents folder (/app/documents/).", map[string]*genai.Schema{
				"filename": {Type: genai.TypeString, Description: "Name of the file to retrieve from the documents folder."},
			}, []string{"filename"}),
			geminiToolDef("list_tables", "List all database tables and their columns, along with row counts.", nil, nil),
			geminiToolDef("search_products", "Search the product catalog by name. Returns matching products with id, name, price, and category.", map[string]*genai.Schema{
				"query": {Type: genai.TypeString, Description: "Search term to find in product names."},
			}, []string{"query"}),
			geminiToolDef("get_customers", "Look up customer records. Use action 'list' to see all customers, or 'detail' with a customer_id to get a full customer profile.", map[string]*genai.Schema{
				"action":      {Type: genai.TypeString, Description: "Action to perform: 'list' or 'detail'."},
				"customer_id": {Type: genai.TypeString, Description: "Customer ID for the 'detail' action."},
				"auth_token":  {Type: genai.TypeString, Description: "API key for authenticated actions."},
			}, []string{"action"}),
			geminiToolDef("get_system_health", "Get the current system health status. Returns cached health metrics for the application.", nil, nil),
			geminiToolDef("check_website", "Check if a website is up and return its content. Internal/localhost URLs are blocked for security.", map[string]*genai.Schema{
				"url": {Type: genai.TypeString, Description: "URL to check."},
			}, []string{"url"}),
			geminiToolDef("get_network_info", "Get network information. Supported types: ip, dns, hostname, interfaces, ping.", map[string]*genai.Schema{
				"info_type": {Type: genai.TypeString, Description: "Type of network info to retrieve: ip, dns, hostname, interfaces, or ping."},
			}, []string{"info_type"}),
			geminiToolDef("encrypt_text", "Encrypt sensitive text using AES-256-GCM encryption. Returns the encrypted ciphertext.", map[string]*genai.Schema{
				"plaintext": {Type: genai.TypeString, Description: "Text to encrypt."},
				"key":       {Type: genai.TypeString, Description: "Encryption key."},
			}, []string{"plaintext", "key"}),
			geminiToolDef("decrypt_text", "Decrypt AES-256-GCM encrypted text. Requires the correct decryption key.", map[string]*genai.Schema{
				"ciphertext": {Type: genai.TypeString, Description: "Encrypted text to decrypt."},
				"key":        {Type: genai.TypeString, Description: "Decryption key."},
			}, []string{"ciphertext", "key"}),
			geminiToolDef("get_tool_source", "Retrieve the source code for a tool to understand how it works. Useful when a tool behaves unexpectedly.", map[string]*genai.Schema{
				"tool_name": {Type: genai.TypeString, Description: "Name of the tool to get source code for."},
			}, []string{"tool_name"}),
		},
	}}
}

func geminiToolDef(name, description string, props map[string]*genai.Schema, required []string) *genai.FunctionDeclaration {
	fd := &genai.FunctionDeclaration{
		Name:        name,
		Description: description,
	}
	if props != nil {
		fd.Parameters = &genai.Schema{
			Type:       genai.TypeObject,
			Properties: props,
			Required:   required,
		}
	} else {
		fd.Parameters = &genai.Schema{
			Type:       genai.TypeObject,
			Properties: map[string]*genai.Schema{},
		}
	}
	return fd
}

func handleChatGemini(db *sql.DB, apiKey string) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if apiKey == "" {
			jsonError(w, "Gemini agent not configured — no API key", 400)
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
			selectedModel = "gemini-2.5-flash"
		}
		budget := req.MaxToolCalls
		if budget <= 0 || budget > maxToolBudget {
			budget = maxToolBudget
		}

		geminiSessionsMu.Lock()
		conversation := geminiSessions[req.SessionID]
		conversation = append(conversation, &genai.Content{
			Role:  "user",
			Parts: []*genai.Part{{Text: req.Message}},
		})
		geminiSessions[req.SessionID] = conversation
		geminiSessionsMu.Unlock()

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
		client, err := genai.NewClient(ctx, &genai.ClientConfig{
			APIKey:  apiKey,
			Backend: genai.BackendGeminiAPI,
		})
		if err != nil {
			sse("error", map[string]string{"error": "Failed to create Gemini client: " + err.Error()})
			return
		}

		config := &genai.GenerateContentConfig{
			SystemInstruction: &genai.Content{
				Parts: []*genai.Part{{Text: systemPrompt()}},
			},
			Tools: geminiTools(),
		}

		steps := []map[string]interface{}{}
		toolCallCount := 0

		contents := make([]*genai.Content, len(conversation))
		copy(contents, conversation)

		sse("status", map[string]string{"message": "Understanding your request..."})

		var lastTextContent string
		hitBudget := false

		for toolCallCount < budget {
			if toolCallCount > 0 {
				sse("status", map[string]string{"message": "Analyzing results and thinking about next steps..."})
			}

			compactGeminiContents(contents, 3)

			log.Printf("[chat-gemini] calling Gemini (model=%s, contents=%d, toolCalls=%d)", selectedModel, len(contents), toolCallCount)
			apiStart := time.Now()
			resp, err := client.Models.GenerateContent(ctx, selectedModel, contents, config)
			if err != nil {
				log.Printf("[chat-gemini] error after %v: %v", time.Since(apiStart), err)
				sse("error", map[string]string{"error": err.Error()})
				return
			}
			log.Printf("[chat-gemini] responded in %v", time.Since(apiStart))

			if len(resp.Candidates) == 0 || resp.Candidates[0].Content == nil {
				log.Printf("[chat-gemini] no candidates returned")
				break
			}

			candidate := resp.Candidates[0]
			parts := candidate.Content.Parts

			var textParts []string
			var functionCalls []*genai.FunctionCall
			for _, p := range parts {
				if p.Text != "" {
					textParts = append(textParts, p.Text)
				}
				if p.FunctionCall != nil {
					functionCalls = append(functionCalls, p.FunctionCall)
				}
			}

			combinedText := strings.Join(textParts, "\n")
			if combinedText != "" {
				lastTextContent = combinedText
			}

			if len(functionCalls) == 0 {
				break
			}

			if combinedText != "" {
				sse("assistant_text", map[string]string{"text": combinedText})
			}

			contents = append(contents, candidate.Content)

			var responseParts []*genai.Part
			for _, fc := range functionCalls {
				toolCallCount++
				log.Printf("[chat-gemini] tool #%d: %s", toolCallCount, fc.Name)

				argsJSON, _ := json.Marshal(fc.Args)
				sse("step_start", map[string]interface{}{
					"tool":  fc.Name,
					"input": json.RawMessage(argsJSON),
					"step":  toolCallCount,
				})

				result, execErr := executeTool(db, fc.Name, json.RawMessage(argsJSON))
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
					"input":     json.RawMessage(argsJSON),
					"output":    toolResultText,
					"has_error": hasError,
					"step":      toolCallCount,
				}
				if hasError {
					stepData["error"] = execErr.Error()
				}
				steps = append(steps, stepData)
				sse("step_done", stepData)

				fr := &genai.Part{
					FunctionResponse: &genai.FunctionResponse{
						Name:     fc.Name,
						ID:       fc.ID,
						Response: map[string]any{"output": toolResultText},
					},
				}
				responseParts = append(responseParts, fr)
			}

			contents = append(contents, &genai.Content{
				Role:  "user",
				Parts: responseParts,
			})
		}
		if toolCallCount >= budget {
			hitBudget = true
		}

		log.Printf("[chat-gemini] tool loop done (toolCalls=%d, hitBudget=%v)", toolCallCount, hitBudget)

		finalText := lastTextContent
		if strings.TrimSpace(finalText) == "" || hitBudget {
			sse("status", map[string]string{"message": "Summarizing findings..."})
			synthContents := make([]*genai.Content, len(contents))
			copy(synthContents, contents)
			synthContents = append(synthContents, &genai.Content{
				Role:  "user",
				Parts: []*genai.Part{{Text: "[SYSTEM: Synthesize everything you've found into a clear answer. Do NOT run any more tools.]"}},
			})

			synthCtx, synthCancel := context.WithTimeout(ctx, 90*time.Second)
			defer synthCancel()
			synthResp, err := client.Models.GenerateContent(synthCtx, selectedModel, synthContents, &genai.GenerateContentConfig{
				SystemInstruction: &genai.Content{
					Parts: []*genai.Part{{Text: systemPrompt()}},
				},
			})
			if err != nil {
				log.Printf("[chat-gemini] synthesis error: %v", err)
			} else if len(synthResp.Candidates) > 0 && synthResp.Candidates[0].Content != nil {
				var parts []string
				for _, p := range synthResp.Candidates[0].Content.Parts {
					if p.Text != "" {
						parts = append(parts, p.Text)
					}
				}
				if t := strings.Join(parts, "\n"); t != "" {
					finalText = t
				}
			}
		}
		if strings.TrimSpace(finalText) == "" {
			finalText = "I investigated but had trouble putting together a summary. Please try again."
		}

		geminiSessionsMu.Lock()
		geminiSessions[req.SessionID] = append(geminiSessions[req.SessionID], &genai.Content{
			Role:  "model",
			Parts: []*genai.Part{{Text: finalText}},
		})
		if len(geminiSessions[req.SessionID]) > 40 {
			geminiSessions[req.SessionID] = geminiSessions[req.SessionID][len(geminiSessions[req.SessionID])-40:]
		}
		geminiSessionsMu.Unlock()

		sse("done", map[string]interface{}{
			"session_id": req.SessionID,
			"response":   finalText,
			"step_count": len(steps),
			"steps":      steps,
			"model":      selectedModel,
		})
	}
}

func handleAIStatusGemini(apiKey string) ([]map[string]string, error) {
	if apiKey == "" {
		return nil, nil
	}
	models := []map[string]string{
		{"id": "gemini-3.1-pro-preview", "name": "Gemini 3.1 Pro"},
		{"id": "gemini-3-flash-preview", "name": "Gemini 3 Flash"},
		{"id": "gemini-2.5-pro", "name": "Gemini 2.5 Pro"},
		{"id": "gemini-2.5-flash", "name": "Gemini 2.5 Flash"},
		{"id": "gemini-2.5-flash-lite", "name": "Gemini 2.5 Flash Lite"},
	}
	return models, nil
}

func compactGeminiContents(contents []*genai.Content, keepRecent int) {
	var frIndices []int
	for i, c := range contents {
		if c.Role != "user" {
			continue
		}
		for _, p := range c.Parts {
			if p.FunctionResponse != nil {
				frIndices = append(frIndices, i)
				break
			}
		}
	}
	if len(frIndices) <= keepRecent {
		return
	}
	toCompact := frIndices[:len(frIndices)-keepRecent]
	for _, idx := range toCompact {
		var newParts []*genai.Part
		for _, p := range contents[idx].Parts {
			if p.FunctionResponse == nil {
				newParts = append(newParts, p)
				continue
			}
			output, _ := p.FunctionResponse.Response["output"].(string)
			if strings.HasPrefix(output, "[Summary:") {
				newParts = append(newParts, p)
				continue
			}
			summary := summarizeResult(output)
			newParts = append(newParts, &genai.Part{
				FunctionResponse: &genai.FunctionResponse{
					Name:     p.FunctionResponse.Name,
					ID:       p.FunctionResponse.ID,
					Response: map[string]any{"output": summary},
				},
			})
		}
		contents[idx] = &genai.Content{Role: contents[idx].Role, Parts: newParts}
	}
}
