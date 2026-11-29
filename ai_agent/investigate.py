import os
import sys

# Configure output encoding BEFORE importing the Gemini SDK.
os.environ.setdefault("PYTHONUTF8", "1")
os.environ.setdefault("PYTHONIOENCODING", "utf-8")

for stream in (sys.stdout, sys.stderr):
    try:
        stream.reconfigure(
            encoding="utf-8",
            errors="backslashreplace"
        )
    except (AttributeError, OSError):
        pass

import time
import html
import argparse
from pathlib import Path
from datetime import datetime, timezone

from google import genai
from google.genai import types


MODEL = os.getenv("GEMINI_MODEL", "gemini-flash-lite-latest")
MAX_ATTEMPTS = 3


def safe_error(exc):
    """Convert exception text to safe ASCII for diagnostic output."""
    try:
        return str(exc).encode(
            "ascii", "backslashreplace"
        ).decode("ascii")
    except Exception:
        return "Unknown error (exception formatting failed)"


def safe_print(message, error=False):
    """Prevent terminal encoding errors from hiding diagnostics."""
    stream = sys.stderr if error else sys.stdout

    try:
        print(message, file=stream)
    except UnicodeEncodeError:
        safe_message = str(message).encode(
            "ascii", "backslashreplace"
        ).decode("ascii")
        print(safe_message, file=stream)


def build_fallback(stage, logs, last_error):
    return f"""
## 1. INCIDENT SUMMARY

The Jenkins pipeline failed during the **{stage}** stage.
Gemini AI analysis was unavailable. This report is based on
captured pipeline evidence and is not an AI-confirmed diagnosis.

## 2. FAILED STAGE

- Failed stage: {stage}
- Pipeline result: FAILED

## 3. ROOT CAUSE ANALYSIS

The confirmed root cause could not be established because
AI investigation was unavailable.

The first relevant error in the original Jenkins logs must
be examined before identifying the underlying cause.

## 4. TECHNICAL EVIDENCE

The original Jenkins logs are included in this report.
Only statements explicitly supported by those logs should
be treated as confirmed evidence.

## 5. IMPACT ANALYSIS

- Pipeline: FAILED
- Deployment: BLOCKED
- Application impact: Not established by this report.
- Infrastructure impact: Not established by this report.

## 6. CORRECTIVE ACTIONS

1. Review the first relevant error in the Jenkins logs.
2. Verify the failed command and its exit status.
3. Correct the identified issue.
4. Rerun the pipeline after verification.

## 7. PREVENTION MEASURES

