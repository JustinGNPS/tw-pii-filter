# Troubleshooting

Read only the section matching the observed failure. Never print `.env` or its values while diagnosing.

## Python not found

The beta supports Python 3.10 through 3.12. Recommend Python 3.11 from python.org and ask the user to enable `Add python.exe to PATH`. Do not install Python globally without explicit approval.

## Git not found

The standalone skill downloads the public repository with Git. Ask the user to install Git for Windows, then rerun `install.ps1`. Do not replace the repository URL with an unverified mirror.

## Upstream settings missing

Run `configure.ps1` in an interactive terminal. The user must type the API key into the hidden prompt. Do not ask for the key in chat and do not pass it as a command-line argument.

## NER or OCR import failure

- OCR is installed from `proxy/requirements.txt`; rerun `install.ps1`.
- The semantic layer is optional and installed only with `install.ps1 -WithNer`.
- Do not loosen pinned dependency versions to work around an import error without repository evidence and tests.

## Port 8000 is busy

First request `http://127.0.0.1:8000/healthz`. If it is PrivAI Guard, reuse it. If it is another service, choose another port rather than terminating an unknown process.

## Claude Code answers but no proxy traffic appears

Protection is not proven active. Check that Claude Code was started by `start.ps1`, then inspect `/healthz`. `traffic.requests` must increase after a synthetic test request. Never describe the session as protected solely because Claude Code returned an answer.

## Chrome extension

Run the installed repository's `啟動.bat`, choose option 2, and follow the Chrome prompt. Loading an unpacked extension requires a user confirmation and cannot be automated safely.
