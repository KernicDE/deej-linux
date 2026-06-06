package main

import (
	"bufio"
	"encoding/json"
	"fmt"
	"os"
	"os/exec"
	"strings"
)

// PipeWireNode represents a node from pw-dump
type PipeWireNode struct {
	ID   int    `json:"id"`
	Type string `json:"type"`
	Info struct {
		Props map[string]interface{} `json:"props"`
	} `json:"info"`
}

func main() {
	fmt.Println("=== PipeWire Direct Demo ===")
	fmt.Println("Monitoring audio streams via pw-dump --monitor")
	fmt.Println("(Press Ctrl+C to exit)")
	fmt.Println()

	// Start pw-dump --monitor
	cmd := exec.Command("pw-dump", "--monitor")
	stdout, err := cmd.StdoutPipe()
	if err != nil {
		fmt.Fprintf(os.Stderr, "Failed to create stdout pipe: %v\n", err)
		os.Exit(1)
	}

	if err := cmd.Start(); err != nil {
		fmt.Fprintf(os.Stderr, "Failed to start pw-dump: %v\n", err)
		os.Exit(1)
	}
	defer cmd.Process.Kill()

	// pw-dump --monitor outputs a full JSON array on each change
	scanner := bufio.NewScanner(stdout)
	var buffer strings.Builder

	for scanner.Scan() {
		line := scanner.Text()
		buffer.WriteString(line)
		buffer.WriteString("\n")

		// Try to parse when we see a closing bracket
		if strings.TrimSpace(line) == "]" {
			data := buffer.String()
			buffer.Reset()

			var nodes []PipeWireNode
			if err := json.Unmarshal([]byte(data), &nodes); err != nil {
				continue // partial output, skip
			}

			processNodes(nodes)
		}
	}
}

func processNodes(nodes []PipeWireNode) {
	fmt.Println("\n--- Active Audio Sessions ---")
	found := false

	for _, node := range nodes {
		if node.Type != "PipeWire:Interface:Node" {
			continue
		}

		props := node.Info.Props
		if props == nil {
			continue
		}

		mediaClass, _ := props["media.class"].(string)
		if mediaClass != "Stream/Output/Audio" {
			continue
		}

		binary, _ := props["application.process.binary"].(string)
		name, _ := props["node.name"].(string)
		appName, _ := props["application.name"].(string)
		pidFloat, _ := props["application.process.id"].(float64)
		serialFloat, _ := props["object.serial"].(float64)

		if binary == "" {
			continue
		}

		found = true
		fmt.Printf("  Node ID: %d | Serial: %.0f | Binary: %s | Name: %s | App: %s | PID: %.0f\n",
			node.ID, serialFloat, binary, name, appName, pidFloat)
	}

	if !found {
		fmt.Println("  (no active audio streams found)")
	}
	fmt.Println()
}
