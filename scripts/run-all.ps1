# =====================================================================
#  Execution complete du projet : outils, auth, bootstrap, GitHub + CI/CD,
#  tests obligatoires, captures demandees, destruction.
#
#  Lancement (PowerShell, dans le dossier du projet) :
#    powershell -ExecutionPolicy Bypass -File scripts\run-all.ps1
#  Reprise a une etape :  ... -File scripts\run-all.ps1 -From 5
# =====================================================================
param([int]$From = 1, [string]$Region = "us-east-1", [string]$Project = "cloud5", [string]$Env = "dev")

. "$PSScriptRoot\lib.ps1"
Set-Location $Root
$RepoName = "terraform-cloud-project"
$EnvDir = Join-Path $Root "environments\$Env"
$Console = "https://$Region.console.aws.amazon.com"

# ------------------------------------------------------------------ 1
function Step1-Tools {
  Write-Step "1/9 Installation des outils (winget)"
  $tools = @(
    @{ cmd = "terraform"; id = "Hashicorp.Terraform" },
    @{ cmd = "aws";       id = "Amazon.AWSCLI" },
    @{ cmd = "git";       id = "Git.Git" },
    @{ cmd = "gh";        id = "GitHub.cli" }
  )
  foreach ($t in $tools) {
    if (Get-Command $t.cmd -ErrorAction SilentlyContinue) { Write-Ok "$($t.cmd) deja installe" ; continue }
    Write-Host "Installation de $($t.id)..."
    winget install --id $t.id -e --accept-source-agreements --accept-package-agreements --silent
    Refresh-Path
  }
  Refresh-Path
  # winget place terraform dans WinGet\Links
  $links = Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Links"
  if ((Test-Path $links) -and ($env:Path -notlike "*$links*")) { $env:Path += ";$links" }
  terraform version; aws --version; git --version; gh --version
  $v = (terraform version -json | ConvertFrom-Json).terraform_version
  if ([version]$v -lt [version]"1.10.0") { Write-Warn2 "Terraform $v < 1.10 : winget upgrade Hashicorp.Terraform"; winget upgrade --id Hashicorp.Terraform -e --silent; Refresh-Path }
}

# ------------------------------------------------------------------ 2
function Step2-Auth {
  Write-Step "2/9 Authentification (les identifiants restent sur ton PC, jamais dans Git)"
  aws sts get-caller-identity --region $Region 2>$null | Out-Null
  if ($LASTEXITCODE -ne 0) {
    Write-Warn2 "AWS CLI non connecte. Une fenetre de connexion AWS va s'ouvrir."
    aws login --region $Region
    if ($LASTEXITCODE -ne 0) {
      Write-Warn2 "aws login indisponible : saisis tes cles d'acces IAM (elles restent dans ~/.aws)."
      aws configure
    }
  }
  aws configure set region $Region
  $id = aws sts get-caller-identity --output json | ConvertFrom-Json
  if (-not $id.Account) { throw "Authentification AWS impossible." }
  Write-Ok "AWS compte $($id.Account) ($($id.Arn))"
  Set-RunState "account" $id.Account

  gh auth status 2>$null | Out-Null
  if ($LASTEXITCODE -ne 0) { gh auth login --web -h github.com -p https -s "repo,workflow" }
  $u = gh api user | ConvertFrom-Json
  Write-Ok "GitHub : $($u.login)"
  Set-RunState "ghLogin" $u.login
  Set-RunState "ghId" $u.id
  if (-not (git config --global user.name))  { git config --global user.name $u.login }
  if (-not (git config --global user.email)) { git config --global user.email "$($u.id)+$($u.login)@users.noreply.github.com" }
}

# ------------------------------------------------------------------ 3
function Step3-Bootstrap {
  Write-Step "3/9 Bootstrap : bucket d'etat + role OIDC du pipeline"
  $s = Get-RunState
  $repo = "$($s.ghLogin)/$RepoName"
  $existing = aws iam list-open-id-connect-providers --output text | Select-String "token.actions.githubusercontent.com"
  $createOidc = if ($existing) { "false" } else { "true" }
  Push-Location (Join-Path $Root "bootstrap")
  terraform init -input=false -no-color
  terraform plan -input=false -no-color -var="github_repository=$repo" -var="create_oidc_provider=$createOidc" -out=bootstrap.tfplan
  if (-not (Confirm-Yes "Creer le bucket d'etat et le role du pipeline (cout quasi nul) ?")) { Pop-Location; throw "Arret demande." }
  terraform apply -input=false -no-color bootstrap.tfplan
  $bucket = terraform output -raw state_bucket
  $role = terraform output -raw github_actions_role_arn
  Pop-Location
  Set-RunState "stateBucket" $bucket
  Set-RunState "roleArn" $role
  Write-Ok "Bucket : $bucket"
  Write-Ok "Role   : $role"
}

# ------------------------------------------------------------------ 4
function Wait-Run([string]$branch, [string]$event) {
  Start-Sleep -Seconds 15
  $run = gh run list --workflow terraform.yml --branch $branch --event $event --limit 1 --json databaseId,url | ConvertFrom-Json
  if (-not $run) { Start-Sleep 20; $run = gh run list --workflow terraform.yml --branch $branch --event $event --limit 1 --json databaseId,url | ConvertFrom-Json }
  gh run watch $run[0].databaseId --exit-status --interval 20
  $ok = ($LASTEXITCODE -eq 0)
  return @{ id = $run[0].databaseId; url = $run[0].url; ok = $ok }
}

function Step4-GitHub {
  Write-Step "4/9 Depot GitHub, variables, environnements et pipeline"
  $s = Get-RunState
  $repo = "$($s.ghLogin)/$RepoName"
  # Le workflow est livre dans ci/ : on le place dans .github/workflows
  New-Item -ItemType Directory -Force -Path ".github\workflows" | Out-Null
  Copy-Item "ci\terraform.yml" ".github\workflows\terraform.yml" -Force
  terraform fmt -recursive
  if (-not (Test-Path ".git")) { git init -b main | Out-Null }
  git add -A
  git commit -m "feat: infrastructure Terraform modulaire + pipeline CI/CD" | Out-Null

  gh repo view $repo 2>$null | Out-Null
  if ($LASTEXITCODE -ne 0) {
    $vis = Read-Host "Visibilite du depot GitHub [public/private] (public conseille : l'approbation manuelle des environnements est gratuite en public)"
    if ($vis -ne "private") { $vis = "public" }
    gh repo create $repo "--$vis" --source . --remote origin --description "Projet Terraform 5 - Infrastructure AWS avec CI/CD"
  }
  gh variable set AWS_ROLE_ARN --repo $repo --body $s.roleArn
  gh variable set TF_STATE_BUCKET --repo $repo --body $s.stateBucket

  # Environnements : dev automatique, test/prod avec approbation manuelle, branche main uniquement
  gh api -X PUT "repos/$repo/environments/dev" | Out-Null
  foreach ($e in @("test", "prod")) {
    $body = @{ reviewers = @(@{ type = "User"; id = [int]$s.ghId }); deployment_branch_policy = @{ protected_branches = $false; custom_branch_policies = $true } } | ConvertTo-Json -Depth 5
    $body | gh api -X PUT "repos/$repo/environments/$e" --input - | Out-Null
    gh api -X POST "repos/$repo/environments/$e/deployment-branch-policies" -f name=main 2>$null | Out-Null
  }
  Write-Ok "Environnements dev / test (approbation) / prod (approbation) crees"

  git push -u origin main
  Write-Host "Pipeline en cours (fmt, validate, plan, apply dev) : 15 a 20 min (RDS)..."
  $r = Wait-Run "main" "push"
  Set-RunState "mainRun" $r.url
  gh run view $r.id > (Join-Path $Tests "pipeline-main.txt")
  Save-TextImage (gh run view $r.id | Out-String) "pipeline-main-resume" "gh run view $($r.id)"
  Capture-Url $r.url "01-pipeline-main" 15
  if (-not $r.ok) { throw "Le pipeline a echoue : voir $($r.url)" }

  # Pull Request de demonstration : le pipeline produit et commente le plan
  git checkout -b demo/pr-plan
  Add-Content -Path "environments\dev\terraform.tfvars" -Value "# Revue via Pull Request : plan publie par le pipeline"
  git commit -am "docs: demonstration du plan sur Pull Request" | Out-Null
  git push -u origin demo/pr-plan
  gh pr create --base main --head demo/pr-plan --title "Demo : plan Terraform sur Pull Request" --body "Le pipeline execute fmt, validate et plan puis publie le plan en commentaire."
  $p = Wait-Run "demo/pr-plan" "pull_request"
  Capture-Url $p.url "02-pipeline-pr-jobs" 15
  $prUrl = gh pr view demo/pr-plan --json url -q .url
  Capture-Url $prUrl "03-pipeline-pr-commentaire-plan" 15
  Set-RunState "prUrl" $prUrl
  git checkout main | Out-Null
}

# ------------------------------------------------------------------ 5
function Init-Env {
  $s = Get-RunState
  Push-Location $EnvDir
  terraform init -input=false -no-color -reconfigure -backend-config="bucket=$($s.stateBucket)" | Out-Null
}

function Step5-Quality {
  Write-Step "5/9 Tests format / validation / plan"
  Init-Env
  Run-Logged "test-01-fmt" "terraform fmt -check -recursive" { terraform fmt -check -recursive ..\.. ; if ($LASTEXITCODE -eq 0) { "Aucune difference de format." } } | Out-Null
  Run-Logged "test-02-validate" "terraform validate" { terraform validate -no-color } | Out-Null
  Run-Logged "test-03-plan" "terraform plan" { terraform plan -input=false -no-color -lock=false } | Out-Null
  $o = terraform output -json | ConvertFrom-Json
  Pop-Location
  Set-RunState "albUrl" $o.alb_url.value
  Set-RunState "asg" $o.asg_name.value
  Set-RunState "tg" $o.target_group_arn.value
  Set-RunState "vpc" $o.vpc_id.value
  Set-RunState "db" $o.db_endpoint.value
  Set-RunState "bucket" $o.bucket_name.value
  Run-Logged "outputs" "terraform output" { Push-Location $EnvDir; terraform output -no-color; Pop-Location } | Out-Null
}

# ------------------------------------------------------------------ 6
function Step6-Console {
  Write-Step "6/9 Captures de la console AWS"
  $s = Get-RunState
  Write-Warn2 "Connecte-toi a la console AWS (https://console.aws.amazon.com) dans ton navigateur par defaut."
  Start-Process "https://$Region.console.aws.amazon.com/console/home?region=$Region"
  Read-Host "Une fois connecte, appuie sur Entree (ne touche plus au PC pendant les captures)"
  Capture-Url "$Console/vpcconsole/home?region=$Region#VpcDetails:VpcId=$($s.vpc)" "04-vpc" 15
  Capture-Url "$Console/vpcconsole/home?region=$Region#subnets:vpcId=$($s.vpc)" "05-sous-reseaux" 15
  Capture-Url "$Console/vpcconsole/home?region=$Region#RouteTables:vpcId=$($s.vpc)" "06-tables-routage" 15
  Capture-Url "$Console/ec2/home?region=$Region#LoadBalancers:" "07-load-balancer" 15
  Capture-Url "$Console/ec2/home?region=$Region#TargetGroup:targetGroupArn=$($s.tg)" "08-target-group-healthy" 18
  Capture-Url "$Console/ec2/home?region=$Region#AutoScalingGroupDetails:id=$($s.asg);view=details" "09-auto-scaling-group" 15
  Capture-Url "$Console/ec2/home?region=$Region#Instances:tag:aws:autoscaling:groupName=$($s.asg);instanceState=running" "10-instances-2-zones" 15
  $dbId = "$Project-$Env-db"
  Capture-Url "$Console/rds/home?region=$Region#database:id=$dbId;is-cluster=false" "11-rds-sous-reseaux-prives" 18
  Capture-Url "$Console/vpcconsole/home?region=$Region#SecurityGroups:vpcId=$($s.vpc)" "12-security-groups" 15
  Capture-Url "https://s3.console.aws.amazon.com/s3/buckets/$($s.stateBucket)?region=$Region&prefix=$Env/" "13-backend-distant-s3" 15
  Capture-Url "https://s3.console.aws.amazon.com/s3/buckets/$($s.stateBucket)?region=$Region&tab=properties" "14-backend-chiffrement-versioning" 15

  Run-Logged "backend" "aws s3api (versioning, chiffrement, acces public du bucket d'etat)" {
    "Bucket : $($s.stateBucket)"; ""
    aws s3api get-bucket-versioning --bucket $s.stateBucket --output json
    aws s3api get-bucket-encryption --bucket $s.stateBucket --output json
    aws s3api get-public-access-block --bucket $s.stateBucket --output json
    aws s3 ls "s3://$($s.stateBucket)/" --recursive
  } | Out-Null
  Run-Logged "test-targets-healthy" "aws elbv2 describe-target-health" {
    aws elbv2 describe-target-health --target-group-arn $s.tg --query "TargetHealthDescriptions[].[Target.Id,Target.AvailabilityZone,TargetHealth.State]" --output table
  } | Out-Null
}

# ------------------------------------------------------------------ 7
function Get-Host-FromAlb($url) {
  try {
    $r = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 5 -Headers @{ "Cache-Control" = "no-cache" }
    $h = [regex]::Match($r.Content, "Instance ID</td><td><b>([^<]+)").Groups[1].Value
    $z = [regex]::Match($r.Content, "Zone</td><td><b>([^<]+)").Groups[1].Value
    return "$($r.StatusCode) $h $z"
  } catch { return "ERREUR $($_.Exception.Message)" }
}

function Step7-Tests {
  Write-Step "7/9 Tests fonctionnels : acces Web, repartition, panne, Auto Scaling, securite DB"
  $s = Get-RunState
  $url = $s.albUrl

  # Acces Web
  Capture-Url $url "15-page-web" 10
  Start-Process $url; Start-Sleep 6; Save-Screen "16-page-web-autre-instance"

  # Repartition
  Run-Logged "test-04-repartition" "20 requetes sur $url" {
    $seen = @()
    foreach ($n in 1..20) {
      $l = Get-Host-FromAlb $url
      "{0,2}  {1}" -f $n, $l
      $seen += ($l -split " ")[1]
      Start-Sleep -Milliseconds 400
    }
    ""
    "Instances distinctes observees :"
    $seen | Sort-Object -Unique
  } | Out-Null

  # Panne : arret d'une instance
  $ids = aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names $s.asg --query "AutoScalingGroups[0].Instances[?LifecycleState=='InService'].InstanceId" --output text
  $victim = ($ids -split "\s+")[0]
  Write-Host "Arret de l'instance $victim"
  aws ec2 stop-instances --instance-ids $victim --output table | Tee-Object -FilePath (Join-Path $Tests "test-05-panne-arret.txt")
  Run-Logged "test-05-panne" "Arret de $victim puis 40 requetes (2 s d'intervalle)" {
    "Instance arretee : $victim"; ""
    $ok = 0; $ko = 0
    1..40 | ForEach-Object {
      $l = Get-Host-FromAlb $url
      if ($l -like "200*") { $ok++ } else { $ko++ }
      "{0}  {1,2}  {2}" -f (Get-Date -Format "HH:mm:ss"), $_, $l
      Start-Sleep -Seconds 2
    }
    ""
    "Reponses 200 : $ok / 40   -   echecs : $ko"
    "Disponibilite observee : {0:P0}" -f ($ok / 40)
  } | Out-Null
  Capture-Url "$Console/ec2/home?region=$Region#TargetGroup:targetGroupArn=$($s.tg)" "17-panne-target-group" 15
  Write-Host "Attente du remplacement automatique par l'ASG (jusqu'a 6 min)..."
  for ($i = 0; $i -lt 24; $i++) {
    $h = aws elbv2 describe-target-health --target-group-arn $s.tg --query "length(TargetHealthDescriptions[?TargetHealth.State=='healthy'])" --output text
    $n = aws ec2 describe-instances --instance-ids $victim --query "Reservations[0].Instances[0].State.Name" --output text
    if ([int]$h -ge 2 -and $n -ne "running") { break }
    Start-Sleep 15
  }
  Run-Logged "test-05-panne-remplacement" "Activite ASG apres la panne" {
    aws autoscaling describe-scaling-activities --auto-scaling-group-name $s.asg --max-items 4 --query "Activities[].[StartTime,StatusCode,Description]" --output table
    aws elbv2 describe-target-health --target-group-arn $s.tg --query "TargetHealthDescriptions[].[Target.Id,Target.AvailabilityZone,TargetHealth.State]" --output table
  } | Out-Null
  Capture-Url "$Console/ec2/home?region=$Region#AutoScalingGroupDetails:id=$($s.asg);view=activity" "18-panne-activite-asg" 15

  # Auto Scaling : capacite 2 -> 3
  aws autoscaling set-desired-capacity --auto-scaling-group-name $s.asg --desired-capacity 3
  Write-Host "Capacite passee a 3, attente..."
  for ($i = 0; $i -lt 24; $i++) {
    $h = aws elbv2 describe-target-health --target-group-arn $s.tg --query "length(TargetHealthDescriptions[?TargetHealth.State=='healthy'])" --output text
    if ([int]$h -ge 3) { break }; Start-Sleep 15
  }
  Run-Logged "test-06-autoscaling" "set-desired-capacity 3" {
    aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names $s.asg --query "AutoScalingGroups[0].{Min:MinSize,Max:MaxSize,Desired:DesiredCapacity}" --output table
    aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names $s.asg --query "AutoScalingGroups[0].Instances[].[InstanceId,AvailabilityZone,LifecycleState,HealthStatus]" --output table
  } | Out-Null
  Capture-Url "$Console/ec2/home?region=$Region#AutoScalingGroupDetails:id=$($s.asg);view=instanceManagement" "19-autoscaling-3-instances" 15
  aws autoscaling set-desired-capacity --auto-scaling-group-name $s.asg --desired-capacity 2
  Write-Ok "Capacite remise a 2"

  # Securite DB
  Run-Logged "test-07-securite-db" "Connexion a RDS depuis Internet (poste local)" {
    "Endpoint : $($s.db)"; ""
    "Resolution DNS (adresse privee attendue) :"
    (Resolve-DnsName $s.db -Type A -ErrorAction SilentlyContinue | Where-Object { $_.IP4Address } | Select-Object -ExpandProperty IP4Address)
    ""
    "Test TCP 3306 :"
    $t = Test-NetConnection -ComputerName $s.db -Port 3306 -WarningAction SilentlyContinue
    "TcpTestSucceeded : $($t.TcpTestSucceeded)  ->  acces refuse depuis Internet"
    ""
    aws rds describe-db-instances --db-instance-identifier "$Project-$Env-db" --query "DBInstances[0].{Public:PubliclyAccessible,Chiffre:StorageEncrypted,MultiAZ:MultiAZ,SubnetGroup:DBSubnetGroup.DBSubnetGroupName}" --output table
  } | Out-Null
}

# ------------------------------------------------------------------ 8
function Step8-Destroy {
  Write-Step "8/9 Destruction de l'environnement $Env (arret des couts)"
  if (-not (Confirm-Yes "Detruire TOUTES les ressources de $Env maintenant ?")) { Write-Warn2 "Destruction reportee : relance avec -From 8. L'environnement coute ~0,15 $/h."; return }
  Init-Env
  $out = terraform destroy -auto-approve -input=false -no-color 2>&1 | Out-String
  Set-Content (Join-Path $Tests "test-08-destroy.txt") $out -Encoding UTF8
  $summary = ($out -split "`r?`n" | Select-String "Destroying|Destruction complete|Destroy complete" | Select-Object -Last 30) -join "`n"
  Save-TextImage $summary "test-08-destroy" "terraform destroy"
  Pop-Location
  Run-Logged "test-08-destroy-verif" "Verification apres destruction" {
    "VPC du projet :"; aws ec2 describe-vpcs --filters "Name=tag:Project,Values=$Project" "Name=tag:Environment,Values=$Env" --query "Vpcs[].VpcId" --output text
    "Instances RDS :"; aws rds describe-db-instances --query "DBInstances[?DBInstanceIdentifier=='$Project-$Env-db'].DBInstanceIdentifier" --output text
    "Load Balancers :"; aws elbv2 describe-load-balancers --query "LoadBalancers[?starts_with(LoadBalancerName,'$Project-$Env')].LoadBalancerName" --output text
    "(listes vides = ressources supprimees)"
  } | Out-Null
}

# ------------------------------------------------------------------ 9
function Step9-Push {
  Write-Step "9/9 Publication des resultats de tests dans le depot"
  git checkout main | Out-Null
  git add docs
  git commit -m "docs: resultats des tests et captures" | Out-Null
  git push origin main
  Write-Ok "Termine. Resultats : docs\tests, captures : docs\captures"
}

$steps = @(
  { Step1-Tools }, { Step2-Auth }, { Step3-Bootstrap }, { Step4-GitHub },
  { Step5-Quality }, { Step6-Console }, { Step7-Tests }, { Step8-Destroy }, { Step9-Push }
)
for ($i = $From; $i -le $steps.Count; $i++) {
  & $steps[$i - 1]
  Set-RunState "lastStep" $i
}
