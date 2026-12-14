#!/usr/bin/env bash
# Builds dist/cypress-openai.zip, the package uploaded at platform.openai.com/plugins.
#
# OpenAI reads plugin.json and mcp.json from the ZIP root. Keep them in this folder, not the
# repository root: Copilot and Cursor also load root manifests, and the OpenAI auth block in
# mcp.json is not valid Agent Plugins config for them.
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT

cp "$repo/openai/plugin.json" "$repo/openai/mcp.json" "$repo/LICENSE" "$stage/"
cp -RL "$repo/skills" "$stage/skills"
# cypress-cloud-cli matches the same Cloud prompts as cypress-cloud-mcp and stops when cy-cloud is
# missing, which it always is in ChatGPT. The hosted MCP tools answer those prompts here.
rm -rf "$stage/skills/cypress-cloud-cli"
mkdir "$stage/assets"
cp "$repo/assets/cypress-logo.png" "$stage/assets/"

mkdir -p "$repo/dist"
rm -f "$repo/dist/cypress-openai.zip"
(cd "$stage" && zip -r -X -D -q "$repo/dist/cypress-openai.zip" . -x '*.DS_Store')
echo "Built dist/cypress-openai.zip"
