#!/bin/bash
# Test script for filelist processing system

set -o nounset -o errexit

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test configuration
TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FLAVOR_ROOT="${TEST_DIR}/flavor"
MOUNT_POINT="${TEST_DIR}/mount"
YAML_FILE="${FLAVOR_ROOT}/files.yml"
PROCESS_FILELIST="${TEST_DIR}/../bin/process-filelist"

echo -e "${YELLOW}=== Filelist Processing System Test ===${NC}"
echo "Test directory: ${TEST_DIR}"
echo "Flavor root: ${FLAVOR_ROOT}"
echo "Mount point: ${MOUNT_POINT}"
echo "YAML file: ${YAML_FILE}"
echo ""

# Function to print test results
print_result() {
    local test_name="$1"
    local result="$2"
    if [ "$result" = "PASS" ]; then
        echo -e "${GREEN}✓ ${test_name}: PASS${NC}"
    else
        echo -e "${RED}✗ ${test_name}: FAIL${NC}"
    fi
}

# Function to check if file exists and has correct permissions
check_file() {
    local file_path="$1"
    local expected_mode="${2:-}"
    local expected_owner="${3:-}"
    
    if [ ! -f "$file_path" ]; then
        echo "FAIL - File does not exist"
        return 1
    fi
    
    if [ -n "$expected_mode" ]; then
        local actual_mode
        actual_mode=$(stat -c "%a" "$file_path")
        if [ "$actual_mode" != "$expected_mode" ]; then
            echo "FAIL - Expected mode $expected_mode, got $actual_mode"
            return 1
        fi
    fi
    
    if [ -n "$expected_owner" ]; then
        local actual_owner
        actual_owner=$(stat -c "%u:%g" "$file_path")
        if [ "$actual_owner" != "$expected_owner" ]; then
            echo "FAIL - Expected owner $expected_owner, got $actual_owner"
            return 1
        fi
    fi
    
    echo "PASS"
    return 0
}

# Clean up previous test
echo -e "${YELLOW}Cleaning up previous test...${NC}"
rm -rf "${MOUNT_POINT}"/*
mkdir -p "${MOUNT_POINT}"

# Test 1: Check if Python script exists and is executable
echo -e "${YELLOW}Test 1: Check Python script${NC}"
if [ -x "${TEST_DIR}/../bin/process-filelist.py" ]; then
    print_result "Python script executable" "PASS"
else
    print_result "Python script executable" "FAIL"
    exit 1
fi

# Test 2: Check if wrapper script exists and is executable
echo -e "${YELLOW}Test 2: Check wrapper script${NC}"
if [ -x "${PROCESS_FILELIST}" ]; then
    print_result "Wrapper script executable" "PASS"
else
    print_result "Wrapper script executable" "FAIL"
    exit 1
fi

# Test 3: Test Python script directly (generate bash script only)
echo -e "${YELLOW}Test 3: Generate bash script from YAML${NC}"
TEMP_SCRIPT=$(mktemp)
if python3 "${TEST_DIR}/../bin/process-filelist.py" \
    "${YAML_FILE}" \
    "${MOUNT_POINT}" \
    "${FLAVOR_ROOT}" \
    -o "${TEMP_SCRIPT}"; then
    print_result "Bash script generation" "PASS"
    echo "Generated script preview:"
    head -20 "${TEMP_SCRIPT}"
    echo "..."
else
    print_result "Bash script generation" "FAIL"
    exit 1
fi
rm -f "${TEMP_SCRIPT}"

# Test 4: Test full filelist processing
echo -e "${YELLOW}Test 4: Full filelist processing${NC}"
if "${PROCESS_FILELIST}" "${YAML_FILE}" "${MOUNT_POINT}" "${FLAVOR_ROOT}"; then
    print_result "Filelist processing execution" "PASS"
else
    print_result "Filelist processing execution" "FAIL"
    exit 1
fi

# Test 5: Verify file operations
echo -e "${YELLOW}Test 5: Verify file operations${NC}"

# Check if test.conf was copied
result=$(check_file "${MOUNT_POINT}/etc/test.conf")
print_result "test.conf copied to /etc/" "$result"

# Check if app.service was copied with correct permissions
result=$(check_file "${MOUNT_POINT}/etc/systemd/system/app.service" "644")
print_result "app.service copied with mode 644" "$result"

# Check if .bashrc was copied to user directory
result=$(check_file "${MOUNT_POINT}/home/testuser/.bashrc")
print_result ".bashrc copied to /home/testuser/" "$result"

# Test 6: Check directory structure
echo -e "${YELLOW}Test 6: Check directory structure${NC}"
if [ -d "${MOUNT_POINT}/home/testuser" ]; then
    print_result "User directory created" "PASS"
else
    print_result "User directory created" "FAIL"
fi

if [ -d "${MOUNT_POINT}/etc/systemd/system" ]; then
    print_result "Systemd directory exists" "PASS"
else
    print_result "Systemd directory exists" "FAIL"
fi

# Test 7: Test error handling (non-existent YAML file)
echo -e "${YELLOW}Test 7: Error handling${NC}"
if "${PROCESS_FILELIST}" "/nonexistent/file.yml" "${MOUNT_POINT}" "${FLAVOR_ROOT}" 2>/dev/null; then
    print_result "Non-existent YAML handling" "FAIL"
else
    print_result "Non-existent YAML handling" "PASS"
fi

# Show final directory structure
echo -e "${YELLOW}Final directory structure:${NC}"
find "${MOUNT_POINT}" -type f -exec ls -la {} \; 2>/dev/null || true

echo ""
echo -e "${GREEN}=== Test completed ===${NC}"
echo "Check the results above to verify all tests passed."
