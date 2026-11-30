# ForgeAI Cloudflare Deployment Script
Set-Location -Path "website"

Write-Host "--- Checking Cloudflare Authentication ---" -ForegroundColor Cyan
npx wrangler whoami
if ($LASTEXITCODE -ne 0) {
    Write-Host "You need to login to Cloudflare first." -ForegroundColor Yellow
    npx wrangler login
}

Write-Host "--- Installing dependencies ---" -ForegroundColor Cyan
npm install

Write-Host "--- Building website ---" -ForegroundColor Cyan
npm run build

Write-Host "--- Deploying to Cloudflare Pages ---" -ForegroundColor Cyan
# Try to create the project if it doesn't exist (errors if exists, which we ignore)
npx wrangler pages project create forgeai --production-branch main 2>$null

# Deploy
npx wrangler pages deploy dist --project-name forgeai

Write-Host "--- Deployment complete! ---" -ForegroundColor Green
Pause
