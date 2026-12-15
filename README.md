Laboratório prático de força bruta com Kali Linux e Medusa, em ambiente isolado 
(rede host-only no VirtualBox), com os seguintes cenários:

- Força bruta em FTP contra Metasploitable 2, validando a credencial padrão 
  msfadmin/msfadmin devido à ausência de rate limiting no serviço;
- Enumeração de usuários via SMB (enum4linux, NULL session) seguida de password 
  spraying contra a Metasploitable 2;
- Automação de tentativas de login no DVWA, com um script Python que trata o 
  token anti-CSRF do formulário, validando a credencial padrão admin/password.

O DVWA foi instalado localmente na VM Kali (Apache + MariaDB), já que a 
Metasploitable 2 não traz o DVWA pré-instalado e seu PHP é incompatível com 
versões atuais — essa diferença de topologia está documentada no README.

O repositório inclui wordlists de exemplo, scripts de automação (shell e Python) 
e, para cada cenário, recomendações de mitigação (rate limiting, bloqueio de 
conta, desativação de NULL session em SMB, MFA, CAPTCHA no formulário web, entre 
outras).
