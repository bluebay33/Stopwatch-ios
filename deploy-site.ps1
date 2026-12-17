# MarkLap 技术支持页 + 隐私政策页 部署到 Cloudflare Pages（项目 marklap）
# 页面源文件在 site\，纯静态。App Store Connect 里填：
#   技术支持网址 = https://<项目域名>/
#   隐私政策网址 = https://<项目域名>/privacy.html
# 第一次运行会先创建 Pages 项目；之后再运行只做发布。
# 如果 wrangler 报 "Not logged in"，先在终端里运行一次 wrangler login（会弹浏览器授权）。
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

# wrangler 装在 npm 全局目录，兜底刷新 PATH
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","User") + ";" +
            [System.Environment]::GetEnvironmentVariable("Path","Machine")

$projects = wrangler pages project list 2>$null | Out-String
if ($projects -notmatch '\bmarklap\b') {
    wrangler pages project create marklap --production-branch main
}

wrangler pages deploy (Join-Path $root 'site') --project-name=marklap --branch=main --commit-dirty=true
