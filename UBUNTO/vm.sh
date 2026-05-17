#!/bin/bash

# === VM State ===
ACC=0
PC=0
PROGRAM=()
declare -A LABELS

# === Load Program File ===
if [ -z "$1" ]; then
    echo "Usage: ./vm.sh program.txt"
    exit 1
fi

if [ ! -f "$1" ]; then
    echo "Error: Program file not found!"
    exit 1
fi

mapfile -t RAW_LINES < "$1"

# === First Pass: Remove labels and record their positions ===
adjusted_index=0
for i in "${!RAW_LINES[@]}"; do
    LINE=$(echo "${RAW_LINES[$i]}" | xargs)

    # Skip empty or comment lines
    [[ -z "$LINE" || "$LINE" == \#* ]] && continue

    if [[ "$LINE" == *: ]]; then
        LABEL="${LINE%:}"
        LABELS["$LABEL"]=$adjusted_index
    else
        PROGRAM+=("$LINE")
        ((adjusted_index++))
    fi
done

# === VM Execution Loop ===
while [ "$PC" -lt "${#PROGRAM[@]}" ]; do
    LINE="${PROGRAM[$PC]}"
    INST=$(echo "$LINE" | cut -d ' ' -f1 | xargs)
    ARG=$(echo "$LINE" | cut -d ' ' -f2- | xargs)
    INST=$(echo "$INST" | tr '[:lower:]' '[:upper:]')

    # Validate arguments
    case "$INST" in
        LOAD|ADD|SUB|MUL|DIV|MOD)
            if ! [[ "$ARG" =~ ^-?[0-9]+$ ]]; then
                echo "Error: Invalid number '$ARG' at line $((PC+1))"
                exit 1
            fi
            ;;
        JMP|JZ|JNZ)
            if [ -z "${LABELS[$ARG]}" ]; then
                echo "Error: Undefined label '$ARG' at line $((PC+1))"
                exit 1
            fi
            ;;
    esac

    # Execute instructions
    case "$INST" in
        LOAD)
            ACC=$ARG
            ;;
        ADD)
            ACC=$((ACC + ARG))
            ;;
        SUB)
            ACC=$((ACC - ARG))
            ;;
        MUL)
            ACC=$((ACC * ARG))
            ;;
        DIV)
            if [ "$ARG" -eq 0 ]; then
                echo "Error: Division by zero at line $((PC+1))"
                exit 1
            fi
            ACC=$((ACC / ARG))
            ;;
        MOD)
            ACC=$((ACC % ARG))
            ;;
        INPUT)
            read -p "Enter value: " ACC
            if ! [[ "$ACC" =~ ^-?[0-9]+$ ]]; then
                echo "Invalid input. Must be a number."
                exit 1
            fi
            ;;
        PRINT)
            echo "Output: $ACC"
            ;;
        HALT)
            echo "Program halted."
            break
            ;;
        JMP)
            PC=${LABELS[$ARG]}
            continue
            ;;
        JZ)
            if [ "$ACC" -eq 0 ]; then
                PC=${LABELS[$ARG]}
                continue
            fi
            ;;
        JNZ)
            if [ "$ACC" -ne 0 ]; then
                PC=${LABELS[$ARG]}
                continue
            fi
            ;;
        *)
            echo "Unknown instruction at line $((PC+1)): $INST"
            exit 1
            ;;
    esac

    ((PC++))
done

