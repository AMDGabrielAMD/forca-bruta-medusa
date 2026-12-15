# Laboratório de Força Bruta com Kali Linux e Medusa

Projeto prático de pentest em ambiente controlado, simulando ataques de força bruta
contra serviços e aplicações intencionalmente vulneráveis, com objetivo educacional:
entender a mecânica dos ataques para saber como **detectá-los e mitigá-los**.

> ⚠️ **Aviso legal e ético**: todos os testes aqui descritos foram realizados **exclusivamente**
> em máquinas virtuais isoladas em rede interna (host-only), de minha própria propriedade,
> usando distribuições criadas para fins de treinamento (Metasploitable 2, DVWA).
> Nunca execute essas técnicas contra sistemas, redes ou contas que não sejam suas ou sem
> autorização explícita por escrito. Força bruta não autorizada é crime (no Brasil, entre
> outros, pode se enquadrar na Lei 12.737/2012 e no Marco Civil da Internet).

---

## 1. Objetivo

- Configurar um laboratório isolado para testes de segurança ofensiva.
- Executar e documentar três cenários de força bruta:
  1. **FTP** (Metasploitable 2) com Medusa.
  2. **Formulário web de login do DVWA** com automação de tentativas.
  3. **SMB** (Metasploitable 2) com enumeração de usuários + password spraying.
- Validar os acessos obtidos e propor medidas de mitigação para cada cenário.

---

## 2. Ambiente de Laboratório

### 2.1 Máquinas virtuais e topologia

Importante: neste laboratório os alvos **não estão todos no mesmo lugar**. Isso é
intencional e está documentado abaixo, porque muda a forma como cada ataque é executado.

| VM | Função | IP (exemplo) |
|---|---|---|
| Kali Linux | Máquina atacante (Medusa, Nmap, enum4linux) **e também servidor do DVWA** | 192.168.56.10 / `127.0.0.1` |
| Metasploitable 2 | Alvo vulnerável de rede (FTP, SMB) | 192.168.56.102 |

- **FTP e SMB (Metasploitable 2):** os ataques trafegam pela rede host-only, do Kali
  (192.168.56.10) até a Metasploitable 2 (192.168.56.102) — cenário clássico de "atacante
  externo" na mesma sub-rede.
- **DVWA:** diferente do que foi planejado inicialmente, o Metasploitable 2 **não vem com
  o DVWA pré-instalado**. Para este laboratório, o DVWA foi instalado manualmente **dentro
  da própria VM Kali** (Apache + PHP + MariaDB locais), e não na Metasploitable. Ou seja,
  neste cenário específico o "ataque" ao formulário web acontece contra `127.0.0.1` /
  `localhost`, na mesma máquina do atacante — vale registrar essa diferença, pois em um
  pentest real o alvo web estaria em outro host.

### 2.2 Rede

- VirtualBox → **Host-only Adapter** (ex.: `vboxnet0`) entre Kali e Metasploitable 2,
  garantindo que o tráfego de ataque FTP/SMB fique isolado da rede física/da internet.
- Para instalar o DVWA foi necessário adicionar temporariamente um **segundo adaptador de
  rede NAT** apenas no Kali (sem remover o host-only), só para baixar pacotes/repositório
  via internet. Esse adaptador NAT pode ser desativado depois da instalação, voltando o
  Kali a operar isolado na rede host-only.

Verificação de conectividade a partir do Kali:

```bash
ip a                           # confirma o IP do Kali na rede host-only
ping -c 3 192.168.56.102       # confirma que a Metasploitable 2 responde
```

Para descobrir o IP da Metasploitable 2 (caso o `ifconfig` não esteja disponível no PATH
padrão dela, algo comum em distros antigas):

```bash
# dentro da própria Metasploitable 2
/sbin/ifconfig

# OU, a partir do Kali, varrendo a sub-rede host-only
sudo nmap -sn 192.168.56.0/24
```

### 2.3 Reconhecimento inicial (Nmap)

Antes de qualquer ataque de força bruta, é fundamental mapear os serviços expostos na
Metasploitable 2:

```bash
nmap -sV -p- 192.168.56.102 -oN nmap_full_scan.txt
```

Serviços relevantes esperados: `21/ftp`, `22/ssh`, `139,445/smb`, entre outros. O serviço
HTTP do DVWA, neste laboratório, é verificado localmente no Kali:

```bash
nmap -sV -p80 127.0.0.1
```

---

## 3. Wordlists

Wordlists simples usadas nos testes, incluídas na pasta [`/wordlists`](./wordlists):

- `usuarios.txt` — nomes de usuário comuns/padrão do Metasploitable 2 e DVWA.
- `senhas.txt` — senhas fracas/comuns, incluindo as senhas padrão conhecidas do
  Metasploitable 2 (`msfadmin`, `user`, etc.) e entradas típicas de listas como `rockyou.txt`
  (aqui reduzida a um subconjunto pedagógico).

> Em um teste real, listas maiores como `rockyou.txt` (presente em `/usr/share/wordlists/`
> no Kali, bastando descompactar com `gunzip`) podem ser usadas, mas para fins didáticos e
> de tempo de execução, uma wordlist pequena e direcionada é mais eficiente.

---

## 4. Cenário 1 — Força bruta em FTP (Medusa)

### 4.1 Comando

```bash
medusa -h 192.168.56.102 -U wordlists/usuarios.txt -P wordlists/senhas.txt -M ftp -t 4
```

Parâmetros:
- `-h` : host alvo
- `-U` / `-P` : wordlists de usuário e senha
- `-M ftp` : módulo do protocolo
- `-t 4` : threads paralelas (manter baixo para não derrubar o serviço/VM)

Script completo: [`scripts/ftp_bruteforce.sh`](./scripts/ftp_bruteforce.sh)

### 4.2 Validação do acesso obtido

Após o Medusa reportar uma combinação válida (ex.: `msfadmin:msfadmin`), validar manualmente:

```bash
ftp 192.168.56.102
# login: msfadmin / senha: msfadmin
ls
```

### 4.3 Resultado esperado

O Metasploitable 2 é propositalmente configurado com credenciais fracas e sem bloqueio de
tentativas, então o Medusa encontra a credencial válida rapidamente — demonstrando a
ausência de rate limiting / account lockout nesse serviço.

### 4.4 Mitigações

- Desabilitar login FTP anônimo e com credenciais fracas/padrão.
- Implementar **rate limiting** e **bloqueio temporário de IP** após N tentativas falhas
  (ex.: `fail2ban`).
- Preferir SFTP/FTPS (criptografado) a FTP puro.
- Política de senhas fortes + MFA onde possível.
- Monitorar logs (`/var/log/vsftpd.log` ou equivalente) e gerar alertas para múltiplas
  falhas de autenticação em curto intervalo.

---

## 5. Cenário 2 — Automação de tentativas no formulário de login do DVWA

### 5.0 Nota sobre a instalação (importante)

O Metasploitable 2 **não vem com o DVWA pronto**, e sua versão do PHP (5.2) é antiga
demais para rodar builds atuais do DVWA sem retrabalho. Por isso, para este laboratório,
o DVWA foi instalado **diretamente na VM Kali**:

- Apache2 + PHP + `libapache2-mod-php` instalados no Kali.
- MariaDB instalado e rodando **localmente no Kali** (`127.0.0.1:3306`).
- Repositório oficial clonado em `/var/www/html/dvwa` (`git clone
  https://github.com/digininja/DVWA.git`).
- `config.inc.php` apontando para o banco local:
  ```php
  $_DVWA[ 'db_server' ]   = '127.0.0.1';
  $_DVWA[ 'db_database' ] = 'dvwa';
  $_DVWA[ 'db_user' ]     = 'dvwa';
  $_DVWA[ 'db_password' ] = 'p@ssw0rd';
  ```
- Banco e usuário criados no MariaDB e o schema inicializado via
  `http://127.0.0.1/dvwa/setup.php` → **"Create / Reset Database"**.
- Login padrão do DVWA (credencial fixa, criada pelo próprio schema):
  **usuário `admin` / senha `password`** — essa é exatamente o tipo de credencial óbvia
  que o ataque de força bruta deste cenário tenta redescobrir.

**Consequência para o ataque:** diferente dos cenários de FTP e SMB (que atacam a
Metasploitable 2 através da rede host-only), o alvo deste cenário é `127.0.0.1` /
`localhost`, na própria máquina atacante. Isso foi necessário porque o DVWA ficou
hospedado no Kali, e deve ficar registrado como uma particularidade deste laboratório —
em um teste real, o alvo web estaria, claro, em outro host/servidor.

Para confirmar que o banco está mesmo local (e não em outra VM):
```bash
sudo systemctl status mariadb
sudo ss -tlnp | grep 3306
```

Antes de atacar, configurar o DVWA com **Security Level = Low** (opção dentro do próprio
painel do DVWA, em "DVWA Security"), que é o nível necessário para o formulário de login
aceitar automação sem camadas extras de proteção contra esse tipo de teste.

O DVWA não é um "módulo nativo" do Medusa como FTP/SMB, então a automação contra o
formulário web foi feita com um script Python (ver nota abaixo) em vez do módulo
`web-form` do Medusa, cuja sintaxe varia bastante entre versões e nem sempre lida bem com
o token anti-CSRF do DVWA.

### 5.1 Preparação

1. DVWA com **Security Level = Low**.
2. Capturar os parâmetros do formulário de login (via "Inspecionar" do navegador):
   - Campos: `username`, `password`, `Login`
   - Necessário capturar também o **cookie de sessão (PHPSESSID)** e o **token anti-CSRF
     (`user_token`)** — o DVWA, mesmo em nível Low, expõe esse token no HTML da página de
     login, então é preciso extraí-lo antes de cada tentativa.

### 5.2 Comando (Medusa módulo web-form) — referência

```bash
medusa -h 127.0.0.1 -U wordlists/usuarios.txt -P wordlists/senhas.txt \
  -M web-form \
  -m FORM:"/dvwa/login.php" \
  -m FORM-DATA:"username=^USER^&password=^PASS^&Login=Login" \
  -m FAILED:"Login failed"
```

> Na prática, esse comando pode exigir ajustes finos por versão do Medusa e não trata o
> token CSRF automaticamente. Por isso, o ataque efetivamente executado e validado neste
> laboratório foi feito com o script abaixo.

### 5.3 Script usado (Python) — trata o token CSRF automaticamente

```bash
python3 scripts/dvwa_bruteforce.py http://127.0.0.1/dvwa wordlists/usuarios.txt wordlists/senhas.txt
```

O script faz, para cada tentativa: GET em `login.php` → extrai o `user_token` atual do
HTML → POST com `username`, `password`, `Login` e o token → verifica se a resposta
indica sucesso (sem redirecionar de volta para `login.php`).

### 5.4 Validação

Login manual no navegador em `http://127.0.0.1/dvwa/login.php` com a credencial
encontrada (`admin` / `password`), confirmando acesso ao painel pós-autenticação do DVWA.

### 5.5 Mitigações

- CAPTCHA após N tentativas falhas.
- Bloqueio/atraso progressivo (exponential backoff) por usuário e por IP.
- Validação correta de token anti-CSRF e de sessão.
- Autenticação multifator.
- WAF (Web Application Firewall) para detectar padrões de automação (ex.: `mod_security`).
- Logs de aplicação com alerta para múltiplas falhas de login no mesmo endpoint.

---

## 6. Cenário 3 — Enumeração de usuários + Password Spraying em SMB

### 6.1 Enumeração de usuários (enum4linux / smbclient)

```bash
enum4linux -U 192.168.56.102 | tee smb_users.txt
```

Isso lista usuários do domínio/sistema via RPC nulo (NULL session), algo que a
Metasploitable 2 permite por configuração insegura padrão.

Extrair só os nomes de usuário encontrados para uma wordlist própria:

```bash
grep "user:" smb_users.txt | awk -F'\\[|\\]' '{print $2}' > wordlists/usuarios_smb.txt
```

### 6.2 Password Spraying com Medusa

Diferente do força bruta tradicional (muitas senhas por usuário), o **password spraying**
testa **poucas senhas comuns contra muitos usuários**, reduzindo o risco de lockout:

```bash
medusa -H wordlists/usuarios_smb.txt -u "senha_comum1" -M smbnt -t 4
```

ou testando uma pequena lista de senhas contra todos os usuários enumerados:

```bash
medusa -U wordlists/usuarios_smb.txt -P wordlists/senhas_spray.txt -h 192.168.56.102 -M smbnt -t 2
```

Script completo: [`scripts/smb_spray.sh`](./scripts/smb_spray.sh)

### 6.3 Validação

```bash
smbclient -L //192.168.56.102 -U 'usuario_encontrado%senha_encontrada'
```

### 6.4 Mitigações

- Desabilitar **NULL sessions** no SMB (impede enumeração anônima de usuários).
- Política de bloqueio de conta (account lockout policy) bem calibrada — considerando que
  password spraying tenta driblar lockouts tradicionais, usar detecção baseada em
  **múltiplos usuários falhando a mesma senha em curto intervalo**.
- Monitoramento com SIEM para padrões de spraying (muitas contas, poucas tentativas cada).
- Desabilitar SMBv1 e usar autenticação Kerberos quando possível.
- Segmentação de rede e firewall restringindo exposição de SMB.

---

## 7. Lições de ambiente (problemas reais encontrados no setup)

Durante a montagem deste laboratório, alguns detalhes práticos valem registro, pois são
erros comuns de quem está começando com Kali/Metasploitable:

- `ipconfig` é comando do Windows; no Linux (Kali e Metasploitable 2) o correto é
  `ifconfig` (ou `ip a`). Em distros mais antigas, `ifconfig` pode não estar no `$PATH` do
  usuário comum — nesse caso, rodar `/sbin/ifconfig`.
- Ao gerar wordlists rápidas com `echo -e "a\nb\nc" > arquivo.txt`, cuidado com aspas ou
  caracteres extras colados no nome do arquivo (ex.: `pass.txt-`), que fazem o Medusa
  falhar com `Failed to open file ... No such file or directory`. Sempre conferir com
  `ls -la` e `cat arquivo.txt` antes de rodar o ataque.
- O Metasploitable 2 **não inclui o DVWA por padrão** e roda PHP 5.2, incompatível com
  versões atuais do DVWA. A solução adotada foi instalar o DVWA diretamente no Kali
  (Apache + PHP + MariaDB locais), o que muda o alvo desse cenário específico para
  `127.0.0.1`, diferente dos cenários de FTP/SMB (que seguem mirando a Metasploitable 2
  pela rede host-only). Essa diferença está documentada na Seção 5.0.
- Para instalar pacotes/repositórios Git no Kali sem perder o isolamento do laboratório,
  foi usado um segundo adaptador de rede **NAT temporário** (apenas para a instalação),
  mantendo o adaptador host-only ativo para a comunicação com a Metasploitable 2 ao longo
  de todos os ataques.

## 8. Boas práticas gerais observadas

- Sempre isolar o laboratório em rede host-only, sem acesso à internet durante os ataques.
- Documentar comandos, saídas e horários — essencial tanto para fins de aprendizado quanto
  para relatórios reais de pentest.
- Usar threads moderadas (`-t`) para não causar negação de serviço acidental na VM alvo.
- Entender que força bruta é a ferramenta "de último recurso": na prática, 90% das
  mitigações eficazes vêm de **política de senha + MFA + rate limiting + monitoramento**,
  não de "esconder" o serviço.

---

## 9. Estrutura do repositório

```
.
├── README.md
├── wordlists/
│   ├── usuarios.txt
│   ├── senhas.txt
│   └── senhas_spray.txt
├── scripts/
│   ├── ftp_bruteforce.sh
│   ├── dvwa_bruteforce.py
│   └── smb_spray.sh
└── images/
    └── (capturas de tela do laboratório)
```

---

## 10. Referências

- Documentação oficial do Medusa: http://foofus.net/goons/jmk/medusa/medusa.html
- Metasploitable 2 (Rapid7)
- DVWA — Damn Vulnerable Web Application
- OWASP Testing Guide — Testing for Weak Lock Out Mechanism / Brute Force
- Nmap Reference Guide
