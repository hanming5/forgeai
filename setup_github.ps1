# ForgeAI GitHub Setup Script
Write-Host "--- Checking Git Status ---" -ForegroundColor Cyan
git init
git add .
git commit -m "Initial commit: ForgeAI Framework and Community Hub"

Write-Host "--- Creating GitHub Repository ---" -ForegroundColor Cyan
# This will attempt to create a public repo with the name of the current folder
gh repo create forgeai --public --source=. --remote=origin --push

Write-Host "--- GitHub setup complete! ---" -ForegroundColor Green
Pause
