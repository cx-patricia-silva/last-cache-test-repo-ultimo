import subprocess

def run_report(cmd):
    # SAST finding candidate: command injection
    subprocess.call(cmd, shell=True)
