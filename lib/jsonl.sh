# shellcheck shell=bash
# JSONL helpers for trace-tail. No jq dependency.

jsonl_trim() {
  local value=$1
  value=${value#"${value%%[![:space:]]*}"}
  value=${value%"${value##*[![:space:]]}"}
  printf '%s' "$value"
}

jsonl_field() {
  local line=$1 key=$2
  if [[ $line =~ \"$key\"[[:space:]]*:[[:space:]]*\"([^\"]*)\" ]]; then
    printf '%s\n' "${BASH_REMATCH[1]}"
  fi
}

jsonl_number() {
  local line=$1 key=$2
  if [[ $line =~ \"$key\"[[:space:]]*:[[:space:]]*([-0-9.eE+]+) ]]; then
    printf '%s\n' "${BASH_REMATCH[1]}"
  fi
}

jsonl_has_key() {
  local line=$1 key=$2
  if [[ $line =~ \"$key\"[[:space:]]*: ]]; then
    return 0
  fi
  return 1
}

jsonl_summary() {
  local line=$1 keys=$2 out="" key value
  for key in $keys; do
    value=$(jsonl_field "$line" "$key")
    if [ -z "$value" ]; then
      value=$(jsonl_number "$line" "$key")
    fi
    if [ -n "$value" ]; then
      out+="$key=$value "
    fi
  done
  printf '%s\n' "${out% }"
}

jsonl_pretty() {
  local line=$1 out= ch pad i depth=0 in_string=0 escaped=0
  for ((i = 0; i < ${#line}; i++)); do
    ch=${line:i:1}
    if (( in_string )); then
      out+=$ch
      if (( escaped )); then
        escaped=0
      elif [[ $ch == '\\' ]]; then
        escaped=1
      elif [[ $ch == '\"' ]]; then
        in_string=0
      fi
      continue
    fi
    case $ch in
      '\"')
        in_string=1
        out+=$ch
        ;;
      '{'|'[')
        out+=$ch$'\\n'
        ((depth++))
        printf -v pad '%*s' $((depth * 2)) ''
        out+=$pad
        ;;
      '}'|']')
        out+=$'\\n'
        ((depth--))
        if (( depth < 0 )); then
          depth=0
        fi
        printf -v pad '%*s' $((depth * 2)) ''
        out+=$pad
        out+=$ch
        ;;
      ',')
        out+=','$'\\n'
        printf -v pad '%*s' $((depth * 2)) ''
        out+=$pad
        ;;
      ':')
        out+=': '
        ;;
      ' '|$'\\t'|$'\\r')
        ;;
      *)
        out+=$ch
        ;;
    esac
  done
  printf '%s\n' "$out"
}
