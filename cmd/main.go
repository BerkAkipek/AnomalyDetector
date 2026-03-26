package main

import (
	"context"
	"log"
	"net/http"
	"os"

	"github.com/BerkAkipek/anomalyDetector/internal/agent"
	"github.com/BerkAkipek/anomalyDetector/internal/db"
	"github.com/BerkAkipek/anomalyDetector/internal/handlers"
)

func main() {
	ctx := context.Background()

	pool, err := db.NewPool(ctx)
	if err != nil {
		log.Fatalf("failed to connect to database: %v", err)
	}
	defer pool.Close()
	log.Println("database connection established")

	gemini, err := agent.NewGeminiAgent(ctx, agent.Config{
		Model:       "gemini-2.5-flash",
		MaxTokens:   4096,
		Temperature: 0.7,
	})
	if err != nil {
		log.Fatalf("failed to initialize gemini agent: %v", err)
	}
	defer gemini.Close()
	log.Println("gemini agent initialized")

	mux := http.NewServeMux()
	mux.HandleFunc("GET /health", handlers.HealthCheck(pool))
	mux.HandleFunc("GET /models", handlers.ListModels(gemini))
	mux.HandleFunc("POST /chat", handlers.Chat(gemini))

	port := os.Getenv("API_PORT")
	if port == "" {
		port = "8080"
	}

	log.Printf("server listening on :%s", port)
	if err := http.ListenAndServe(":"+port, mux); err != nil {
		log.Fatalf("server error: %v", err)
	}
}
