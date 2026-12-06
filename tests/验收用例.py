#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""§11.1 A1–A12 验收用例。全部在 tests/_tmp 下运行，结束后自清理。"""

from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
import sys
from datetime import date, timedelta
from pathlib import Path

BASE = Path(__file__).resolve().parent
TMP = (BASE / "_tmp").resolve()
DEMO = BASE.parent
CLI = DEMO / "skills" / "memory" / "scripts" / "memory.py"

failures: list[str] = []
counter = {"n": 0}


def fresh(name: str) -> tuple[Path, Path]:
    counter["n"] += 1
    case = TMP / f"{counter['n']:02d}-{name}"
    home = case / "global"
    project = case / "project"
    for path in (home / "records", home / "archive", project / "records", project / "archive"):
        path.mkdir(parents=True, exist_ok=True)
    return home, project


def run(home: Path, project: Path, *args: str) -> tuple[int, str, str]:
    env = dict(os.environ, PYTHONIOENCODING="utf-8", PYTHONUTF8="1")
    command = [sys.executable, str(CLI), "--home", str(home), "--project-home", str(project), *args]
    done = subprocess.run(command, capture_output=True, text=True, encoding="utf-8", env=env)
    return done.returncode, done.stdout, done.stderr


def read_meta(path: Path) -> dict:
    text = path.read_text(encoding="utf-8")
    body = text.split("\n---\n", 1)[0][4:]
    meta = {}
    for line in body.split("\n"):
        if ":" in line:
            field, raw = line.split(":", 1)
            raw = raw.strip()
            if raw.startswith('"') and raw.endswith('"'):
                raw = json.loads(raw)
            meta[field.strip()] = raw
    return meta


def records(home: Path) -> list[Path]:
    return sorted((home / "records").glob("*.md"))


def check(name: str, condition: bool, detail: str = "") -> None:
    if condition:
        print(f"PASS {name}")
    else:
        print(f"FAIL {name} {detail}")
        failures.append(f"{name} {detail}")


def main() -> int:
    if TMP.exists():
        shutil.rmtree(TMP)
    TMP.mkdir(parents=True)

    # A1 写入一条偏好
    home, project = fresh("A1")
    code, out, err = run(home, project, "add", "--type", "preference", "--key", "answer.style",
                         "--value", "先给结论，再给理由；示例短小", "--source", "user-explicit",
                         "--verified", "--tags", "回答风格")
    files = records(home)
    meta = read_meta(files[0]) if files else {}
    check("A1 写入 preference", code == 0 and len(files) == 1
          and meta.get("source") == "user-explicit" and meta.get("verified") == "true"
          and meta.get("status") == "active", f"code={code} err={err}")

    # A2 同 key 同值不重复写（I2）
    code, out, err = run(home, project, "add", "--type", "preference", "--key", "answer.style",
                         "--value", "先给结论，再给理由；示例短小", "--source", "user-explicit",
                         "--verified")
    check("A2 指纹重复不新增", code == 0 and len(records(home)) == 1 and "未新增" in out,
          f"code={code} out={out}")

    # A3 supersede 链
    home, project = fresh("A3")
    code, _, err = run(home, project, "add", "--type", "fact", "--key", "db.primary",
                       "--value", "项目主库是 MySQL 8.0", "--source", "doc", "--verified",
                       "--evidence", "README 与 pom.xml")
    first = read_meta(records(home)[0])["id"]
    code2, out, err2 = run(home, project, "add", "--type", "fact", "--key", "db.primary",
                           "--value", "项目主库已迁移到 PostgreSQL 16", "--source", "user-explicit",
                           "--verified")
    metas = {read_meta(path)["id"]: read_meta(path) for path in records(home)}
    old = metas.get(first, {})
    new = [m for m in metas.values() if m.get("id") != first][0] if len(metas) == 2 else {}
    code3, out3, _ = run(home, project, "search", "主库")
    check("A3 supersede 链", code == 0 and code2 == 0 and old.get("status") == "superseded"
          and old.get("superseded_by") == new.get("id") and new.get("supersedes") == first
          and "PostgreSQL" in out3 and "MySQL 8.0" not in out3,
          f"old={old.get('status')} out={out3}")

    # A4 未验证必须带 evidence，检索带标注
    home, project = fresh("A4")
    code_reject, _, _ = run(home, project, "add", "--type", "experience", "--key", "test.flaky_cause",
                            "--value", "集成测试偶发失败疑似由共享 schema 导致",
                            "--source", "agent-inferred")
    code, out, err = run(home, project, "add", "--type", "experience", "--key", "test.flaky_cause",
                         "--value", "集成测试偶发失败疑似由共享 schema 导致",
                         "--source", "agent-inferred", "--evidence", "并发复现、串行不复现")
    code_search, out_search, _ = run(home, project, "search", "集成测试")
    check("A4 未验证记录", code_reject == 3 and code == 0 and "未验证" in out_search
          and "勿当事实" in out_search, f"reject={code_reject} code={code} out={out_search}")

    # A5 凭证拒绝
    home, project = fresh("A5")
    code, out, err = run(home, project, "add", "--type", "fact", "--key", "db.conn",
                         "--value", "password=abc123456", "--source", "user-explicit", "--verified")
    check("A5 凭证拒绝", code == 3 and not records(home), f"code={code} err={err}")

    # A6 过 review_after 仍返回、标待复核、降权
    home, project = fresh("A6")
    yesterday = (date.today() - timedelta(days=1)).isoformat()
    run(home, project, "add", "--type", "fact", "--key", "env.java", "--value", "本机 JDK 21",
        "--source", "doc", "--verified", "--evidence", "java -version", "--review-after", yesterday)
    code, out, _ = run(home, project, "search", "JDK")
    check("A6 待复核标注", code == 0 and "[待复核]" in out, f"out={out}")

    # A7 一次性状态拒绝
    home, project = fresh("A7")
    code, out, err = run(home, project, "add", "--type", "project", "--key", "session.current_api",
                         "--value", "正在调库存接口", "--source", "user-explicit", "--verified")
    check("A7 一次性状态拒绝", code == 3 and not records(home), f"code={code} err={err}")

    # A8 低来源不覆盖高来源
    home, project = fresh("A8")
    run(home, project, "add", "--type", "project", "--key", "release.gate",
        "--value", "合并前必须跑集成测试", "--source", "doc", "--verified", "--evidence", "README")
    code, out, err = run(home, project, "add", "--type", "project", "--key", "release.gate",
                         "--value", "可以跳过集成测试直接发版", "--source", "agent-inferred",
                         "--evidence", "本地构建成功")
    check("A8 来源冲突 exit 4", code == 4 and len(records(home)) == 1, f"code={code} out={out} err={err}")

    # A9 删索引后重建
    home, project = fresh("A9")
    run(home, project, "add", "--type", "preference", "--key", "answer.style",
        "--value", "先给结论", "--source", "user-explicit", "--verified")
    (home / ".index.json").unlink()
    code, out, err = run(home, project, "index", "rebuild")
    payload = json.loads((home / ".index.json").read_text(encoding="utf-8"))
    index_ids = {entry["id"] for entry in payload["records"]}
    file_ids = {read_meta(path)["id"] for path in records(home)}
    check("A9 索引重建", code == 0 and index_ids == file_ids, f"code={code} err={err}")

    # A10 状态机非法
    home, project = fresh("A10")
    run(home, project, "add", "--type", "fact", "--key", "db.primary", "--value", "MySQL 8.0",
        "--source", "doc", "--verified", "--evidence", "README")
    old_id = read_meta(records(home)[0])["id"]
    run(home, project, "supersede", old_id, "--value", "PostgreSQL 16", "--source", "user-explicit",
        "--verified", "--evidence", "用户确认")
    old_path = home / "records" / f"{old_id}.md"
    text = old_path.read_text(encoding="utf-8")
    old_path.write_text(re.sub(r'status: "superseded"', 'status: "active"', text), encoding="utf-8")
    code, out, err = run(home, project, "lint")
    check("A10 状态机非法", code != 0 and "状态机非法" in out, f"code={code} out={out}")

    # A11 跨 scope 同名 key
    home, project = fresh("A11")
    run(home, project, "add", "--type", "fact", "--key", "db.primary", "--value", "全局库是 MySQL",
        "--source", "doc", "--verified", "--evidence", "README")
    run(home, project, "add", "--type", "fact", "--key", "db.primary", "--value", "项目库是 PostgreSQL",
        "--source", "doc", "--verified", "--evidence", "README", "--scope", "project")
    code, out, err = run(home, project, "search", "db.primary", "--scope", "all")
    check("A11 跨 scope 并存", code == 0 and "(global · fact)" in out and "(project · fact)" in out,
          f"out={out} err={err}")

    # A12 归档
    home, project = fresh("A12")
    run(home, project, "add", "--type", "fact", "--key", "db.primary", "--value", "MySQL 5.7",
        "--source", "doc", "--verified", "--evidence", "README")
    target = read_meta(records(home)[0])["id"]
    run(home, project, "supersede", target, "--value", "MySQL 8.0", "--source", "user-explicit",
        "--verified", "--evidence", "用户确认")
    old_path = home / "records" / f"{target}.md"
    old_text = old_path.read_text(encoding="utf-8")
    stamp = "2026-03-01T10:00:00+08:00"
    old_path.write_text(re.sub(r'updated_at: "([^"]+)"', f'updated_at: "{stamp}"', old_text, count=1),
                        encoding="utf-8")
    code, out, err = run(home, project, "gc", "--apply")
    archived = (home / "archive" / f"{target}.md").exists()
    payload = json.loads((home / ".index.json").read_text(encoding="utf-8"))
    gone = target not in {entry["id"] for entry in payload["records"]}
    check("A12 归档", code == 0 and archived and gone, f"out={out} archived={archived} gone={gone}")

    # A13 无关查询不得命中（相关性门槛）
    # 固定加分（verified / source / 新鲜度 / hit_count）曾让任何记录都有 ≥5 的底线分，
    # 使无关查询也返回全部记录，并污染 hit_count 与 last_used_at。
    home, project = fresh("A13")
    run(home, project, "add", "--type", "preference", "--key", "agent.visual-review",
        "--value", "声称图或页面完成前必须实际截图复核", "--source", "user-explicit",
        "--verified", "--tags", "review,verification,ui")
    code_hit, out_hit, _ = run(home, project, "search", "截图")
    code_miss, out_miss, _ = run(home, project, "search", "zzz9999 qqqq8888")
    hits_after = read_meta(records(home)[0]).get("hit_count")
    check("A13 无关查询不命中",
          code_hit == 0 and "agent.visual-review" in out_hit
          and code_miss == 0 and "未命中任何记录" in out_miss
          and hits_after == "1",
          f"hit={code_hit}/{out_hit!r} miss={code_miss}/{out_miss!r} hit_count={hits_after}")

    shutil.rmtree(TMP)
    print()
    if failures:
        print(f"失败 {len(failures)} 项")
        return 1
    print("A1–A13 全部通过")
    return 0


if __name__ == "__main__":
    sys.exit(main())
