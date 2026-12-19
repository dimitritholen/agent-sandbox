<#
.SYNOPSIS
  Start a fresh, disposable dev container with Claude Code, Codex, Pi, Antigravity and Hermes.

.EXAMPLES
  .\sandbox.ps1 C:\projects\my-tool          # mount a project (read-write) at ~/projects/my-tool
  .\sandbox.ps1 C:\projects\my-tool -ReadOnly
  .\sandbox.ps1                              # no mount, empty ~/projects
  .\sandbox.ps1 -Build                       # (re)build the image first
  .\sandbox.ps1 -Build -NoCache              # rebuild, pulling latest agent versions
  .\sandbox.ps1 C:\projects\my-tool -Run 'claude --version'   # run a command, then exit
#>
param(
  [Parameter(Position = 0)][string]$Project,
  [switch]$Build,
  [switch]$NoCache,
  [switch]$ReadOnly,
  [switch]$Persist,
  [switch]$Reset,
  [string]$Name = 'default',
  [string]$Run,
  [string]$Image = 'agent-sandbox'
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot

$volume = "$Image-home-$Name"
if ($Reset) {
  docker volume rm $volume
  return
}

$haveImage = docker image inspect $Image 2>$null
if ($Build -or $LASTEXITCODE -ne 0) {
  $buildArgs = @('build', '-t', $Image)
  if ($NoCache) { $buildArgs += '--no-cache' }
  docker @buildArgs $root
  if ($LASTEXITCODE -ne 0) { throw 'docker build failed' }
}

$dockerArgs = @('run', '--rm', '--hostname', 'devbox')
$dockerArgs += if ([Console]::IsInputRedirected) { '-i' } else { '-it' }

# Pass only non-empty vars from .env, values via the process env (never written to disk).
$envFile = Join-Path $root '.env'
if (Test-Path $envFile) {
  foreach ($line in Get-Content $envFile) {
    if ($line -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*?)\s*$') {
      $k = $Matches[1]; $value = $Matches[2].Trim('"', "'")
      if ($value) {
        Set-Item -Path "Env:$k" -Value $value
        $dockerArgs += @('-e', $k)
      }
    }
  }
}

if ($Project) {
  $path = (Resolve-Path $Project).Path
  $leaf = Split-Path $path -Leaf
  $mode = if ($ReadOnly) { 'ro' } else { 'rw' }
  $dockerArgs += @('-v', "${path}:/home/dev/projects/${leaf}:${mode}", '-w', "/home/dev/projects/$leaf")
}

if ($Persist) {
  # Named volume over /home/dev. Docker seeds it from the image on first use; after that it keeps
  # logins, agent sessions, shell history, caches and anything cloned into ~/projects.
  $dockerArgs += @('-v', "${volume}:/home/dev")
}

$dockerArgs += $Image
if ($Run) { $dockerArgs += @('zsh', '-lc', $Run) }

docker @dockerArgs
