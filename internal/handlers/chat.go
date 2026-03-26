package handlers

import (
	"encoding/json"
	"net/http"

	"github.com/BerkAkipek/anomalyDetector/internal/agent"
)

type ChatRequest struct {
	Input       string  `json:"input"`
	Model       string  `json:"model"`
	MaxTokens   int32   `json:"max_tokens"`
	Temperature float32 `json:"temperature"`
}

type ChatResponse struct {
	Output string `json:"output"`
}

func Chat(gemini *agent.GeminiAgent) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		var req ChatRequest
		if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
			http.Error(w, "invalid request body", http.StatusBadRequest)
			return
		}

		if req.Input == "" {
			http.Error(w, "input is required", http.StatusBadRequest)
			return
		}

		if req.Model == "" {
			req.Model = "gemini-2.5-flash"
		}
		if req.MaxTokens == 0 {
			req.MaxTokens = 4096
		}
		if req.Temperature == 0 {
			req.Temperature = 0.7
		}

		cfg := agent.Config{
			Model:       req.Model,
			MaxTokens:   req.MaxTokens,
			Temperature: req.Temperature,
		}

		resp, err := gemini.Generate(r.Context(), cfg, req.Input)
		if err != nil {
			http.Error(w, err.Error(), http.StatusInternalServerError)
			return
		}

		w.Header().Set("Content-Type", "application/json")
		json.NewEncoder(w).Encode(ChatResponse{Output: resp.Text})
	}
}
