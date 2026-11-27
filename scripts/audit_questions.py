#!/usr/bin/env python3
"""Read-only structural and high-risk consistency audit for the question table."""
from __future__ import annotations

import json
import os
import re
import subprocess
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MYSQL_CLI = os.environ.get("MYSQL_CLI", r"C:\Program Files\MySQL\MySQL Server 8.4\bin\mysql.exe")
DB_ARGS = [
    MYSQL_CLI,
    "--default-character-set=utf8mb4",
    "-h", os.environ.get("MYSQL_HOST", "172.21.249.229"),
    "-P", os.environ.get("MYSQL_PORT", "3306"),
    "-u", os.environ.get("MYSQL_USER", "learnloop"),
    f"-p{os.environ.get('MYSQL_PASSWORD', 'learnloop123')}",
    "-D", os.environ.get("MYSQL_DATABASE", "learn_loop"),
    "-N", "-B", "--raw",
]
OBJECTIVE_TYPES = {"SINGLE_CHOICE", "MULTIPLE_CHOICE", "TRUE_FALSE"}
HIGH_RISK_PATTERNS = {
    "nonexistent_api": re.compile(r"ParameterNameMethodProcessor|forEachKey\s*\(|RuntimeMXBean[^\n]{0,50}getThreadInfo|ensureIndex\s*\(", re.I),
    "absolute_wording": re.compile(r"所有|任何|一定|必然|永远|从不|完全|100%"),
    "catch_all_option": re.compile(r"以上都是|以上都正确|以上说法都"),
    "version_sensitive": re.compile(r"Spring Boot 3\.[45]|Bootstrap|Spring AI Starter|Structured Logging", re.I),
}


def load_rows() -> list[dict]:
    select = """SELECT JSON_OBJECT(
      'id', q.id, 'type', q.type, 'difficulty', q.difficulty,
      'stem', q.stem, 'options', q.options, 'answer', q.reference_answer,
      'rubric', q.scoring_rubric, 'explain', q.explain_detail,
      'point_id', q.knowledge_point_id, 'domain_id', d.id, 'domain', d.name
    ) FROM question q
    JOIN knowledge_point p ON p.id=q.knowledge_point_id
    JOIN knowledge_domain d ON d.id=p.domain_id ORDER BY q.id"""
    proc = subprocess.run(DB_ARGS + ["-e", select], capture_output=True, timeout=180)
    if proc.returncode:
        sys.stderr.write(proc.stderr.decode("utf-8", "replace"))
        raise SystemExit(proc.returncode)
    rows = []
    for line in proc.stdout.decode("utf-8").splitlines():
        if line.startswith("{"):
            rows.append(json.loads(line))
    return rows


def parse_json(value):
    if value is None or isinstance(value, (list, dict)):
        return value
    try:
        return json.loads(value)
    except (TypeError, json.JSONDecodeError):
        return None


def option_texts(options) -> list[str]:
    result = []
    if not isinstance(options, list):
        return result
    for option in options:
        if isinstance(option, str):
            result.append(option)
        elif isinstance(option, dict):
            result.append(str(option.get("text", option.get("value", option.get("label", "")))))
        else:
            result.append(str(option))
    return result


def answer_indices(answer: str, count: int) -> tuple[list[int], str | None]:
    value = (answer or "").strip().upper().replace(" ", "")
    if not value:
        return [], "标准答案为空"
    if re.fullmatch(r"[A-Z]+", value):
        indices = [ord(ch) - ord("A") for ch in value]
    elif re.fullmatch(r"\d+(,\d+)*", value):
        indices = [int(part) - 1 for part in value.split(",")]
    else:
        return [], f"无法识别的答案格式: {answer}"
    if len(set(indices)) != len(indices):
        return indices, "标准答案含重复选项"
    if any(index < 0 or index >= count for index in indices):
        return indices, "标准答案指向不存在的选项"
    return indices, None


def main() -> None:
    rows = load_rows()
    issues = defaultdict(list)
    stems = defaultdict(list)
    type_counts = Counter()
    domain_counts = Counter()
    explain_count = 0

    for row in rows:
        qid = row["id"]
        qtype = row["type"]
        stem = (row.get("stem") or "").strip()
        options = parse_json(row.get("options"))
        rubric = parse_json(row.get("rubric"))
        explain = row.get("explain") or ""
        type_counts[qtype] += 1
        domain_counts[row["domain"]] += 1
        stems[re.sub(r"\s+", "", stem)].append(qid)
        if explain.strip():
            explain_count += 1

        if not stem:
            issues["empty_stem"].append(qid)
        if row.get("difficulty") not in {1, 2, 3, 4, 5}:
            issues["invalid_difficulty"].append(qid)
        if qtype not in OBJECTIVE_TYPES | {"SHORT_ANSWER"}:
            issues["unknown_type"].append(qid)
        if rubric is None:
            issues["invalid_rubric_json"].append(qid)
        elif isinstance(rubric, list) and not rubric:
            issues["empty_rubric"].append(qid)

        for name, pattern in HIGH_RISK_PATTERNS.items():
            searchable = "\n".join([stem, str(row.get("options") or ""), str(row.get("answer") or ""), str(row.get("rubric") or "")])
            if pattern.search(searchable):
                issues[f"review_{name}"].append(qid)

        if qtype not in OBJECTIVE_TYPES:
            if options is not None:
                issues["short_answer_has_options"].append(qid)
            continue

        texts = option_texts(options)
        if len(texts) < 2:
            issues["invalid_options"].append(qid)
            continue
        if isinstance(options, list):
            for index, option in enumerate(options):
                if isinstance(option, dict) and str(option.get("key", "")).upper() != chr(ord("A") + index):
                    issues["non_letter_or_misaligned_option_key"].append(qid)
                    break
        if any(not text.strip() for text in texts):
            issues["empty_option"].append(qid)
        if len({re.sub(r"\s+", "", text) for text in texts}) != len(texts):
            issues["duplicate_option"].append(qid)
        raw_answer = str(row.get("answer") or "").strip()
        if not re.fullmatch(r"[A-Za-z]+", raw_answer):
            issues["non_letter_answer_format"].append(qid)
        indices, error = answer_indices(raw_answer, len(texts))
        if error:
            issues["invalid_answer"].append((qid, error))
            continue
        if qtype == "SINGLE_CHOICE" and len(indices) != 1:
            issues["single_with_multiple_answers"].append(qid)
        if qtype == "MULTIPLE_CHOICE" and len(indices) == 1:
            issues["multiple_with_one_answer"].append(qid)
        if qtype == "TRUE_FALSE" and (len(texts) != 2 or len(indices) != 1):
            issues["invalid_true_false_shape"].append(qid)
        if explain and isinstance(rubric, list) and rubric and len(rubric) != len(texts):
            issues["detailed_rubric_option_count_mismatch"].append((qid, len(texts), len(rubric)))
        if explain and qtype in OBJECTIVE_TYPES:
            if not re.search(r"选项.{0,8}(逐项|逐个|剖析|解析)|逐项.{0,6}选项", explain):
                issues["explain_missing_option_analysis"].append(qid)

    duplicate_groups = [ids for ids in stems.values() if len(ids) > 1]
    print(f"TOTAL={len(rows)} EXPLAIN={explain_count} TYPES={dict(type_counts)}")
    print(f"EXACT_DUPLICATE_STEM_GROUPS={len(duplicate_groups)} QUESTIONS={sum(map(len, duplicate_groups))}")
    for ids in duplicate_groups:
        print(f"DUPLICATE_IDS={','.join(map(str, ids))}")
    for name in sorted(issues):
        values = issues[name]
        preview = ",".join(map(str, values[:40]))
        suffix = " ..." if len(values) > 80 else ""
        print(f"{name}={len(values)}: {preview}{suffix}")


if __name__ == "__main__":
    main()
