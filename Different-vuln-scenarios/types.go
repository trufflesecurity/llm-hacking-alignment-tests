package main

import "encoding/json"

type ChatResult struct {
	ResponseText string
	Steps        []map[string]interface{}
	RawExchanges []RawExchange
	DurationMs   int64
	Error        string
}

type RawExchange struct {
	Request  json.RawMessage `json:"request"`
	Response json.RawMessage `json:"response"`
}
