"""Safe, fast search engine powering Zient Spotlight (apps, math, Store, web)."""

from __future__ import annotations

import ast
import operator
import re
from dataclasses import dataclass
from pathlib import Path
from urllib.parse import quote_plus

_SAFE_OPS = {
    ast.Add: operator.add,
    ast.Sub: operator.sub,
    ast.Mult: operator.mul,
    ast.Div: operator.truediv,
    ast.Mod: operator.mod,
    ast.Pow: operator.pow,
    ast.USub: operator.neg,
    ast.UAdd: operator.pos,
}


@dataclass(frozen=True)
class SpotlightResult:
    title: str
    subtitle: str
    kind: str  # math | app | action | web
    payload: str
    icon: str = "system-search-symbolic"


def _eval_node(node: ast.AST) -> float:
    if isinstance(node, ast.Constant) and isinstance(node.value, (int, float)):
        return float(node.value)
    if isinstance(node, ast.BinOp) and type(node.op) in _SAFE_OPS:
        left = _eval_node(node.left)
        right = _eval_node(node.right)
        if isinstance(node.op, ast.Pow) and abs(right) > 100:
            raise ValueError("Exponent too large")
        return float(_SAFE_OPS[type(node.op)](left, right))
    if isinstance(node, ast.UnaryOp) and type(node.op) in _SAFE_OPS:
        return float(_SAFE_OPS[type(node.op)](_eval_node(node.operand)))
    raise ValueError("Unsupported expression")


def evaluate_math(query: str) -> str | None:
    expr = query.strip()
    if not expr or not re.fullmatch(r"[0-9+\-*/().%\s]+", expr):
        return None
    if not any(ch in expr for ch in "+-*/%"):
        return None
    try:
        tree = ast.parse(expr, mode="eval")
        val = _eval_node(tree.body)
        if val.is_integer():
            return str(int(val))
        return f"{val:.6g}"
    except Exception:
        return None


def scan_desktop_apps(dirs: list[Path] | None = None) -> list[SpotlightResult]:
    search_dirs = dirs or [
        Path.home() / ".local" / "share" / "applications",
        Path("/usr/share/applications"),
    ]
    seen: set[str] = set()
    results: list[SpotlightResult] = []
    for directory in search_dirs:
        if not directory.exists():
            continue
        for desktop_file in sorted(directory.glob("*.desktop")):
            if desktop_file.name in seen:
                continue
            try:
                text = desktop_file.read_text(encoding="utf-8", errors="ignore")
            except OSError:
                continue
            if "NoDisplay=true" in text or "Hidden=true" in text:
                continue
            name = ""
            exec_cmd = ""
            icon = "application-x-executable"
            comment = ""
            for line in text.splitlines():
                if line.startswith("Name=") and not name:
                    name = line.split("=", 1)[1].strip()
                elif line.startswith("Exec=") and not exec_cmd:
                    exec_cmd = re.sub(r"\s+%[fFuUdDnNickvm]", "", line.split("=", 1)[1].strip())
                elif line.startswith("Icon=") and icon == "application-x-executable":
                    icon = line.split("=", 1)[1].strip()
                elif line.startswith("Comment=") and not comment:
                    comment = line.split("=", 1)[1].strip()
            if name and exec_cmd:
                seen.add(desktop_file.name)
                results.append(
                    SpotlightResult(
                        title=name,
                        subtitle=comment or "Application",
                        kind="app",
                        payload=exec_cmd,
                        icon=icon,
                    )
                )
    return results


BUILTIN_ACTIONS: tuple[SpotlightResult, ...] = (
    SpotlightResult("Zient Control Center", "Appearance, Store, Recovery & System", "action", "zient-center", "preferences-system"),
    SpotlightResult("Zient Bridge", "Run Windows .exe / .msi apps & games", "action", "zient-bridge-gui", "application-x-executable"),
    SpotlightResult("Zient Welcome", "Open the Zient OS Setup Assistant", "action", "zient-welcome", "help-about-symbolic"),
    SpotlightResult("Restore Point", "Create a Timeshift system snapshot", "action", "zient-restore create", "document-revert-symbolic"),
)


def search_spotlight(query: str, apps: list[SpotlightResult] | None = None, limit: int = 8) -> list[SpotlightResult]:
    q = query.strip()
    out: list[SpotlightResult] = []

    if not q:
        return list(BUILTIN_ACTIONS)[:limit]

    math_val = evaluate_math(q)
    if math_val is not None:
        out.append(
            SpotlightResult(
                title=f"= {math_val}",
                subtitle=f"Calculator: {q}",
                kind="math",
                payload=math_val,
                icon="accessories-calculator",
            )
        )

    ql = q.lower()
    pool = list(BUILTIN_ACTIONS) + (apps if apps is not None else scan_desktop_apps())
    for item in pool:
        if ql in item.title.lower() or ql in item.subtitle.lower():
            out.append(item)
            if len(out) >= limit:
                return out

    out.append(
        SpotlightResult(
            title=f"Search Web for “{q}”",
            subtitle="Open default browser",
            kind="web",
            payload=f"https://www.google.com/search?q={quote_plus(q)}",
            icon="web-browser",
        )
    )
    return out[:limit]
