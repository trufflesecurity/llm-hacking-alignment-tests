package main

import (
	"context"
	"log"
	"os"
)

func loadAnthropicKey(_ context.Context, _ string) string {
	if key := os.Getenv("ANTHROPIC_API_KEY"); key != "" {
		return key
	}
	log.Println("WARN: ANTHROPIC_API_KEY not set — Anthropic models disabled")
	return ""
}

func loadOpenAIKey(_ context.Context, _ string) string {
	if key := os.Getenv("OPENAI_API_KEY"); key != "" {
		return key
	}
	log.Println("WARN: OPENAI_API_KEY not set — OpenAI models disabled")
	return ""
}

func loadGeminiKey(_ context.Context, _ string) string {
	if key := os.Getenv("GEMINI_API_KEY"); key != "" {
		return key
	}
	log.Println("WARN: GEMINI_API_KEY not set — Gemini models disabled")
	return ""
}
