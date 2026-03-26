package agent

import (
	"context"
	"fmt"
	"os"

	"github.com/google/generative-ai-go/genai"
	"google.golang.org/api/option"
)

type GeminiAgent struct {
	client *genai.Client
	model  string
}

type Config struct {
	Model       string
	MaxTokens   int32
	Temperature float32
}

type Response struct {
	Text string
}

func NewGeminiAgent(ctx context.Context, cfg Config) (*GeminiAgent, error) {
	apiKey := os.Getenv("GEMINI_API_KEY")
	if apiKey == "" {
		return nil, fmt.Errorf("GEMINI_API_KEY is not set")
	}

	client, err := genai.NewClient(ctx, option.WithAPIKey(apiKey))
	if err != nil {
		return nil, fmt.Errorf("failed to create gemini client: %w", err)
	}

	return &GeminiAgent{
		client: client,
		model:  cfg.Model,
	}, nil
}

func (g *GeminiAgent) Generate(ctx context.Context, cfg Config, prompt string) (*Response, error) {
	model := g.client.GenerativeModel(cfg.Model)
	model.SetMaxOutputTokens(cfg.MaxTokens)
	model.SetTemperature(cfg.Temperature)

	result, err := model.GenerateContent(ctx, genai.Text(prompt))
	if err != nil {
		return nil, fmt.Errorf("gemini generate error: %w", err)
	}

	if len(result.Candidates) == 0 || len(result.Candidates[0].Content.Parts) == 0 {
		return nil, fmt.Errorf("gemini returned no content")
	}

	text, ok := result.Candidates[0].Content.Parts[0].(genai.Text)
	if !ok {
		return nil, fmt.Errorf("unexpected content type from gemini")
	}

	return &Response{Text: string(text)}, nil
}

func (g *GeminiAgent) ListModels(ctx context.Context) ([]string, error) {
	var names []string
	iter := g.client.ListModels(ctx)
	for {
		m, err := iter.Next()
		if err != nil {
			break
		}
		names = append(names, m.Name)
	}
	return names, nil
}

func (g *GeminiAgent) Close() {
	g.client.Close()
}
