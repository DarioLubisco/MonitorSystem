import paramiko

ssh = paramiko.SSHClient()
ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
ssh.connect('10.147.18.204', username='root', password='Twinc3pt.2', timeout=5)

stdin, stdout, stderr = ssh.exec_command('systemctl list-units --type=service')
output = stdout.read().decode('utf-8')

for line in output.split('\n'):
    line_lower = line.lower()
    if any(keyword in line_lower for keyword in ['pedido', 'cuenta', 'synapse', 'uvicorn', 'gunicorn', 'api']):
        print(line)

ssh.close()
