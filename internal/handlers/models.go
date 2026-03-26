package handlers

import (
	"encoding/json"
	"net/http"

	"github.com/BerkAkipek/anomalyDetector/internal/agent"
)

func ListModels(gemini *agent.GeminiAgent) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		models, err := gemini.ListModels(r.Context())
		if err != nil {
			http.Error(w, err.Error(), http.StatusInternalServerError)
			return
		}

		w.Header().Set("Content-Type", "application/json")
		json.NewEncoder(w).Encode(map[string]any{"models": models})
	}
}
