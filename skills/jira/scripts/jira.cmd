@echo off
rem Windows launcher for the Jira skill CLI.
rem Usage: scripts\jira.cmd <command> [args...]
setlocal
set "JIRA_SCRIPT=%~dp0jira"

where py >nul 2>&1
if %ERRORLEVEL%==0 goto use_py
where python >nul 2>&1
if %ERRORLEVEL%==0 goto use_python

echo Python 3 not found in PATH. Install it from https://www.python.org/downloads/ 1>&2
echo or run: py -3 "%JIRA_SCRIPT%" [args] 1>&2
exit /b 3

:use_py
py -3 "%JIRA_SCRIPT%" %*
exit /b %ERRORLEVEL%

:use_python
python "%JIRA_SCRIPT%" %*
exit /b %ERRORLEVEL%
