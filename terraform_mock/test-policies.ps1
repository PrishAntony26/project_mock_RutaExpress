# ============================================
# Test Policy as Code - RutaExpress TO-BE
# ============================================
# Valida que todas las políticas funcionen correctamente

$ErrorActionPreference = "Continue"

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "Policy as Code Validation Tests" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

$PASSED = 0
$FAILED = 0

# Función para ejecutar test
function Run-Test {
    param(
        [string]$TestNum,
        [string]$Description,
        [string]$Command,
        [bool]$ShouldFail
    )

    Write-Host "Test $TestNum : $Description" -ForegroundColor Yellow
    
    $Output = Invoke-Expression "$Command 2>&1" -ErrorAction SilentlyContinue
    $ExitCode = $LASTEXITCODE

    if ($ShouldFail) {
        if ($ExitCode -ne 0) {
            Write-Host "✓ PASSED - Policy correctly blocked invalid configuration" -ForegroundColor Green
            $script:PASSED++
        } else {
            Write-Host "✗ FAILED - Policy should have blocked this configuration" -ForegroundColor Red
            $script:FAILED++
        }
    } else {
        if ($ExitCode -eq 0) {
            Write-Host "✓ PASSED - Valid configuration accepted" -ForegroundColor Green
            $script:PASSED++
        } else {
            Write-Host "✗ FAILED - Valid configuration was rejected" -ForegroundColor Red
            Write-Host $Output
            $script:FAILED++
        }
    }
    Write-Host ""
}

# ============================================
# 1. NAMING CONVENTION TESTS
# ============================================

Write-Host "=== 1. NAMING CONVENTION POLICIES ===" -ForegroundColor Cyan
Write-Host ""

Run-Test "1.1" `
    "Invalid prefix with uppercase and numbers" `
    "terraform plan -var='prefix=INVALID123' -out=nul" `
    $true

Run-Test "1.2" `
    "Valid prefix lowercase" `
    "terraform plan -var='prefix=rtex' -out=nul" `
    $false

Run-Test "1.3" `
    "Invalid environment" `
    "terraform plan -var='environment=development' -out=nul" `
    $true

# ============================================
# 2. SECURITY POLICIES
# ============================================

Write-Host "=== 2. SECURITY POLICIES ===" -ForegroundColor Cyan
Write-Host ""

Run-Test "2.1" `
    "Prod with Basic Redis (insecure)" `
    "terraform plan -var='environment=prod' -var='redis_sku=Basic' -out=nul" `
    $true

Run-Test "2.2" `
    "Prod with Developer APIM (no SLA)" `
    "terraform plan -var='environment=prod' -var='apim_sku=Developer' -out=nul" `
    $true

Run-Test "2.3" `
    "Prod with public Cosmos DB access" `
    "terraform plan -var='environment=prod' -var='cosmosdb_public_network_access_enabled=true' -out=nul" `
    $true

# ============================================
# 3. COST OPTIMIZATION POLICIES
# ============================================

Write-Host "=== 3. COST OPTIMIZATION POLICIES ===" -ForegroundColor Cyan
Write-Host ""

Run-Test "3.1" `
    "Dev with 5 AKS nodes (over limit)" `
    "terraform plan -var='environment=dev' -var='aks_node_count=5' -out=nul" `
    $true

Run-Test "3.2" `
    "Dev with large node size D4s_v3" `
    "terraform plan -var='environment=dev' -var='aks_node_size=Standard_D4s_v3' -out=nul" `
    $true

Run-Test "3.3" `
    "Dev with high Cosmos DB throughput" `
    "terraform plan -var='environment=dev' -var='cosmosdb_throughput=2000' -out=nul" `
    $true

# ============================================
# 4. COMPLIANCE POLICIES
# ============================================

Write-Host "=== 4. COMPLIANCE POLICIES ===" -ForegroundColor Cyan
Write-Host ""

Run-Test "4.1" `
    "Missing Owner tag" `
    "terraform plan -var='tags={Project=\""Test\""}' -out=nul" `
    $true

Run-Test "4.2" `
    "Invalid DataClassification value" `
    "terraform plan -var='tags={Project=\""Test\"",Owner=\""Team\"",CostCenter=\""CC-001\"",DataClassification=\""Secret\""}' -out=nul" `
    $true

# ============================================
# 5. AVAILABILITY POLICIES
# ============================================

Write-Host "=== 5. AVAILABILITY POLICIES ===" -ForegroundColor Cyan
Write-Host ""

Run-Test "5.1" `
    "Prod with only 2 AKS nodes (below SLA requirement)" `
    "terraform plan -var='environment=prod' -var='aks_node_count=2' -out=nul" `
    $true

Run-Test "5.2" `
    "Prod with low Redis capacity" `
    "terraform plan -var='environment=prod' -var='redis_capacity=1' -out=nul" `
    $true

Run-Test "5.3" `
    "Prod with Standard Service Bus (no AZ support)" `
    "terraform plan -var='environment=prod' -var='servicebus_sku=Standard' -out=nul" `
    $true

# ============================================
# 6. BACKUP & DR POLICIES
# ============================================

Write-Host "=== 6. BACKUP & DISASTER RECOVERY POLICIES ===" -ForegroundColor Cyan
Write-Host ""

Run-Test "6.1" `
    "Prod with low log retention (60 days)" `
    "terraform plan -var='environment=prod' -var='log_analytics_retention_days=60' -out=nul" `
    $true

Run-Test "6.2" `
    "Dev with high log retention (90 days, waste money)" `
    "terraform plan -var='environment=dev' -var='log_analytics_retention_days=90' -out=nul" `
    $true

Run-Test "6.3" `
    "Prod with LRS storage (no geo-redundancy)" `
    "terraform plan -var='environment=prod' -var='storage_account_replication=LRS' -out=nul" `
    $true

Run-Test "6.4" `
    "Dev with GRS storage (waste money)" `
    "terraform plan -var='environment=dev' -var='storage_account_replication=GRS' -out=nul" `
    $true

# ============================================
# 7. LOCATION POLICIES
# ============================================

Write-Host "=== 7. LOCATION POLICIES ===" -ForegroundColor Cyan
Write-Host ""

Run-Test "7.1" `
    "Invalid location (not pre-approved)" `
    "terraform plan -var='location=brazilsouth' -out=nul" `
    $true

# ============================================
# 8. NETWORK POLICIES
# ============================================

Write-Host "=== 8. NETWORK POLICIES ===" -ForegroundColor Cyan
Write-Host ""

Run-Test "8.1" `
    "Reserved 192.168.x.x range (on-premises conflict)" `
    "terraform plan -var='vnet_address_space=[\""192.168.0.0/16\""]' -out=nul" `
    $true

# ============================================
# RESULTS SUMMARY
# ============================================

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "Test Results Summary" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "Passed: $PASSED" -ForegroundColor Green
Write-Host "Failed: $FAILED" -ForegroundColor Red
Write-Host ""

if ($FAILED -eq 0) {
    Write-Host "✓ All policy tests passed!" -ForegroundColor Green
    exit 0
} else {
    Write-Host "✗ Some policy tests failed." -ForegroundColor Red
    exit 1
}
