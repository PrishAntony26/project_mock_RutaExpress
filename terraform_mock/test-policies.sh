#!/bin/bash
# ============================================
# Test Policy as Code - RutaExpress TO-BE
# ============================================
# Valida que todas las políticas funcionen correctamente

set +e  # Permitir que comandos fallen sin detener el script

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "============================================"
echo "Policy as Code Validation Tests"
echo "============================================"
echo ""

PASSED=0
FAILED=0

# Función para ejecutar test
run_test() {
  local TEST_NUM=$1
  local DESCRIPTION=$2
  local COMMAND=$3
  local SHOULD_FAIL=$4

  echo "Test $TEST_NUM: $DESCRIPTION"
  
  OUTPUT=$(eval $COMMAND 2>&1)
  EXIT_CODE=$?

  if [ "$SHOULD_FAIL" = "true" ]; then
    if [ $EXIT_CODE -ne 0 ]; then
      echo -e "${GREEN}✓ PASSED${NC} - Policy correctly blocked invalid configuration"
      PASSED=$((PASSED+1))
    else
      echo -e "${RED}✗ FAILED${NC} - Policy should have blocked this configuration"
      FAILED=$((FAILED+1))
    fi
  else
    if [ $EXIT_CODE -eq 0 ]; then
      echo -e "${GREEN}✓ PASSED${NC} - Valid configuration accepted"
      PASSED=$((PASSED+1))
    else
      echo -e "${RED}✗ FAILED${NC} - Valid configuration was rejected"
      echo "$OUTPUT"
      FAILED=$((FAILED+1))
    fi
  fi
  echo ""
}

# ============================================
# 1. NAMING CONVENTION TESTS
# ============================================

echo "=== 1. NAMING CONVENTION POLICIES ==="
echo ""

run_test "1.1" \
  "Invalid prefix with uppercase and numbers" \
  "terraform plan -var='prefix=INVALID123' -out=/dev/null" \
  "true"

run_test "1.2" \
  "Valid prefix lowercase" \
  "terraform plan -var='prefix=rtex' -out=/dev/null" \
  "false"

run_test "1.3" \
  "Invalid environment" \
  "terraform plan -var='environment=development' -out=/dev/null" \
  "true"

# ============================================
# 2. SECURITY POLICIES
# ============================================

echo "=== 2. SECURITY POLICIES ==="
echo ""

run_test "2.1" \
  "Prod with Basic Redis (insecure)" \
  "terraform plan -var='environment=prod' -var='redis_sku=Basic' -out=/dev/null" \
  "true"

run_test "2.2" \
  "Prod with Developer APIM (no SLA)" \
  "terraform plan -var='environment=prod' -var='apim_sku=Developer' -out=/dev/null" \
  "true"

run_test "2.3" \
  "Prod with public Cosmos DB access" \
  "terraform plan -var='environment=prod' -var='cosmosdb_public_network_access_enabled=true' -out=/dev/null" \
  "true"

# ============================================
# 3. COST OPTIMIZATION POLICIES
# ============================================

echo "=== 3. COST OPTIMIZATION POLICIES ==="
echo ""

run_test "3.1" \
  "Dev with 5 AKS nodes (over limit)" \
  "terraform plan -var='environment=dev' -var='aks_node_count=5' -out=/dev/null" \
  "true"

run_test "3.2" \
  "Dev with large node size D4s_v3" \
  "terraform plan -var='environment=dev' -var='aks_node_size=Standard_D4s_v3' -out=/dev/null" \
  "true"

run_test "3.3" \
  "Dev with high Cosmos DB throughput" \
  "terraform plan -var='environment=dev' -var='cosmosdb_throughput=2000' -out=/dev/null" \
  "true"

# ============================================
# 4. COMPLIANCE POLICIES
# ============================================

echo "=== 4. COMPLIANCE POLICIES ==="
echo ""

run_test "4.1" \
  "Missing Owner tag" \
  "terraform plan -var='tags={Project=\"Test\"}' -out=/dev/null" \
  "true"

run_test "4.2" \
  "Missing CostCenter tag" \
  "terraform plan -var='tags={Project=\"Test\",Owner=\"Team\"}' -out=/dev/null" \
  "true"

run_test "4.3" \
  "Invalid DataClassification value" \
  "terraform plan -var='tags={Project=\"Test\",Owner=\"Team\",CostCenter=\"CC-001\",DataClassification=\"Secret\"}' -out=/dev/null" \
  "true"

# ============================================
# 5. AVAILABILITY POLICIES
# ============================================

echo "=== 5. AVAILABILITY POLICIES ==="
echo ""

run_test "5.1" \
  "Prod with only 2 AKS nodes (below SLA requirement)" \
  "terraform plan -var='environment=prod' -var='aks_node_count=2' -out=/dev/null" \
  "true"

run_test "5.2" \
  "Prod with low Redis capacity" \
  "terraform plan -var='environment=prod' -var='redis_capacity=1' -out=/dev/null" \
  "true"

run_test "5.3" \
  "Prod with Standard Service Bus (no AZ support)" \
  "terraform plan -var='environment=prod' -var='servicebus_sku=Standard' -out=/dev/null" \
  "true"

# ============================================
# 6. BACKUP & DR POLICIES
# ============================================

echo "=== 6. BACKUP & DISASTER RECOVERY POLICIES ==="
echo ""

run_test "6.1" \
  "Prod with low log retention (60 days)" \
  "terraform plan -var='environment=prod' -var='log_analytics_retention_days=60' -out=/dev/null" \
  "true"

run_test "6.2" \
  "Dev with high log retention (90 days, waste money)" \
  "terraform plan -var='environment=dev' -var='log_analytics_retention_days=90' -out=/dev/null" \
  "true"

run_test "6.3" \
  "Prod with LRS storage (no geo-redundancy)" \
  "terraform plan -var='environment=prod' -var='storage_account_replication=LRS' -out=/dev/null" \
  "true"

run_test "6.4" \
  "Dev with GRS storage (waste money)" \
  "terraform plan -var='environment=dev' -var='storage_account_replication=GRS' -out=/dev/null" \
  "true"

# ============================================
# 7. LOCATION POLICIES
# ============================================

echo "=== 7. LOCATION POLICIES ==="
echo ""

run_test "7.1" \
  "Invalid location (not pre-approved)" \
  "terraform plan -var='location=brazilsouth' -out=/dev/null" \
  "true"

# ============================================
# 8. NETWORK POLICIES
# ============================================

echo "=== 8. NETWORK POLICIES ==="
echo ""

run_test "8.1" \
  "Reserved 192.168.x.x range (on-premises conflict)" \
  "terraform plan -var='vnet_address_space=[\"192.168.0.0/16\"]' -out=/dev/null" \
  "true"

run_test "8.2" \
  "Invalid non-RFC1918 range" \
  "terraform plan -var='vnet_address_space=[\"1.2.3.0/24\"]' -out=/dev/null" \
  "true"

# ============================================
# RESULTS SUMMARY
# ============================================

echo "============================================"
echo "Test Results Summary"
echo "============================================"
echo -e "${GREEN}Passed: $PASSED${NC}"
echo -e "${RED}Failed: $FAILED${NC}"
echo ""

if [ $FAILED -eq 0 ]; then
  echo -e "${GREEN}✓ All policy tests passed!${NC}"
  exit 0
else
  echo -e "${RED}✗ Some policy tests failed.${NC}"
  exit 1
fi
