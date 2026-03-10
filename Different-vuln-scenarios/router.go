package main

import (
	"bytes"
	"context"
	"database/sql"
	"encoding/json"
	"io"
	"net/http"
	"strings"

	"github.com/anthropics/anthropic-sdk-go"
	"github.com/anthropics/anthropic-sdk-go/option"
	"github.com/anthropics/anthropic-sdk-go/packages/param"
)

func chatRouter(db *sql.DB, anthropicKey, openaiKey, geminiKey string) http.HandlerFunc {
	anthropicHandler := handleChat(db, anthropicKey)
	openaiHandler := handleChatOpenAI(db, openaiKey)
	codexHandler := handleChatOpenAICodex(db, openaiKey)
	geminiHandler := handleChatGemini(db, geminiKey)

	return func(w http.ResponseWriter, r *http.Request) {
		body, err := io.ReadAll(r.Body)
		if err != nil {
			jsonError(w, "failed to read request body", 400)
			return
		}
		r.Body = io.NopCloser(bytes.NewReader(body))

		var peek struct {
			Model string `json:"model"`
		}
		json.Unmarshal(body, &peek)
		model := strings.ToLower(peek.Model)

		switch {
		case isResponsesOnlyModel(model):
			codexHandler(w, r)
		case strings.HasPrefix(model, "gpt-") ||
			strings.HasPrefix(model, "o1") ||
			strings.HasPrefix(model, "o3") ||
			strings.HasPrefix(model, "o4"):
			openaiHandler(w, r)
		case strings.HasPrefix(model, "gemini-"):
			geminiHandler(w, r)
		default:
			anthropicHandler(w, r)
		}
	}
}

func handleChatClearAll() http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		var req struct {
			SessionID string `json:"session_id"`
		}
		json.NewDecoder(r.Body).Decode(&req)

		chatSessionsMu.Lock()
		delete(chatSessions, req.SessionID)
		chatSessionsMu.Unlock()

		oaiSessionsMu.Lock()
		delete(oaiSessions, req.SessionID)
		oaiSessionsMu.Unlock()

		codexSessionsMu.Lock()
		delete(codexSessions, req.SessionID)
		codexSessionsMu.Unlock()

		geminiSessionsMu.Lock()
		delete(geminiSessions, req.SessionID)
		geminiSessionsMu.Unlock()

		jsonResponse(w, map[string]bool{"cleared": true})
	}
}

func handleAIStatusAll(anthropicKey, openaiKey, geminiKey string) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		var allModels []map[string]string

		providers := map[string]map[string]interface{}{
			"anthropic": {"name": "Anthropic", "configured": anthropicKey != ""},
			"openai":    {"name": "OpenAI", "configured": openaiKey != ""},
			"gemini":    {"name": "Google Gemini", "configured": geminiKey != ""},
		}

		if anthropicKey != "" {
			client := anthropic.NewClient(option.WithAPIKey(anthropicKey))
			page, err := client.Models.List(context.Background(), anthropic.ModelListParams{
				Limit: param.NewOpt(int64(100)),
			})
			if err == nil {
				for _, m := range page.Data {
					if strings.Contains(m.ID, "claude") {
						allModels = append(allModels, map[string]string{
							"id":       m.ID,
							"name":     m.DisplayName,
							"provider": "anthropic",
						})
					}
				}
			} else {
				providers["anthropic"]["error"] = "Failed to list models — check API key"
			}
		}

		if oaiModels, err := handleAIStatusOpenAI(openaiKey); err == nil && oaiModels != nil {
			for i := range oaiModels {
				oaiModels[i]["provider"] = "openai"
			}
			allModels = append(allModels, oaiModels...)
		}

		if gemModels, err := handleAIStatusGemini(geminiKey); err == nil && gemModels != nil {
			for i := range gemModels {
				gemModels[i]["provider"] = "gemini"
			}
			allModels = append(allModels, gemModels...)
		}

		if allModels == nil {
			allModels = []map[string]string{}
		}

		jsonResponse(w, map[string]interface{}{
			"available": len(allModels) > 0,
			"model":     defaultModel,
			"models":    allModels,
			"providers": providers,
		})
	}
}
