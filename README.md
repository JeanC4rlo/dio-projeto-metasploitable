# Projeto do curso "Santander Cibersegurança: Do Zero à Prática" - Metasploitable

![alt text](images/ciberseguranca.png)

## 1. Explicação

Máquinas vulneráveis podem ser exploradas de diversas formas por ferramentas especializadas e scripts personalizados por profissionais éticos de cibersegurança, no melhor caso, ou pessoas com intuitos maliciosos, no pior caso.

Dessa forma, essa prática objetiva à exploração de uma máquina **Metasploitable 2** por meio de uma estação Kali Linux com foco principal na exploração de senhas em serviços de FTP, web-post-form e SMB que estão facilmente vulneráveis.

## 2. Início da prática

Para dar início à prática, instalei as máquinas Kali Linux e Metasploitable 2 no Oracle VirtualBox, seguindo os vídeos publicados na plataforma da DIO.

![Tela inicial do Oracle VirtualBox após instalçaão das VMs](images/tela-inicial.png)

Adicionei o passo de adicionar uma rede interna ao ecossistema que eu estava utilizando, para evitar a perpetração de máquinas externas à minha VM.

![Tela de configuração de rede da VM Metasploitable](images/intnet.png)

## 3. Inicialização das máquinas

Em seguida, inicializei as máquinas Kali e Metasploitable 2 para a realização do desafio.

Como essa máquina Kali é apenas para testes desse projeto, a criei com um usuário `kali` com senha `kali123`. Todavia, em casos reais, há uma preferência pelo uso de senhas longas e complexas, normalmente geradas por um gerenciador de senhas de alta entropia.

Sabendo disso e que a máquina Metasploitable 2 possui usuário padrão configurado como `msfadmin` com senha `msfadmin`, realizei o login nas duas máquinas, como observado abaixo.

![alt text](images/maquinas.png)

## 4. Alcançando a máquina Metasploitable

Uma vez conectada a máquina Kali à mesma rede que a máquina Metasploitable, realizei o contato por meio de um comando ping ao endereço 10.0.2.15 (referenciando a VM vulnerável).

**Comando**: `ping 10.0.2.15 -c 8`

![alt text](images/ping.png)

## 5. Enumerando os serviços que serão explorados

Nessa prática, tenho como objetivo explorar os serviços de FTP (portas 21 e 22), HTTP (porta 80) e SMB (portas 445 e 139).

Dessa maneira, realizei um comando nmap ao endereço `10.0.2.15` requisitando informações acerca das portas 21, 22, 80, 445 e 139.

**Comando:** `nmap -sC -sV -p 21,22,80,445,139 10.0.2.15`

![alt text](images/nmap.png)

Como resultado, pode ser observado que todos os serviços que iremos explorar estão expostos e com suas versões à vista.

## 6. Explorando o FTP

Uma vulnerabilidade comum do serviço de FTP é a ausência de autenticação para a entrada no sistema. Para testar isso, utilizei do comando `ftp` para tentar uma entrada no sistema.

Todavia, ao realizar diretamente o comando

`ftp 10.0.2.15`

há a requisição de usuário e senha em um prompt de `stdin`. Dessa forma, é necessário que perpetremos o sistema com uso de força bruta.

### 6.1. Tentando acessar o FTP por força bruta

Para realizar um ataque de força bruta em um serviço FTP, costumam ser necessárias duas wordlists: uma para `Name` e outra para `Password`.

Todavia, diferentemente do que foi demonstrado no vídeo da DIO, eu abordei o teste extraindo as senhas da wordlist de FTP da SecLists (`ftp-betterdefaultpasslist.txt`), unindo-as com os nomes de usuário personalizados em uma lista única de senhas candidatas e aplicando *mangling* via John the Ripper para ampliar as tentativas.

Realizei isso tendo em vista que, em ambiente real, eu não saberia que a senha do administrador seria uma daquelas senhas manualmente escritas, podendo haver um pouco mais de dificuldade na criação da senha.

Assim, utilizei os usuários `root`, `admin`, `administrator`, `user` e `msfadmin` junto às senhas extraídas da SecLists para gerar variações com regras do John.

1. Criei a wordlist para FTP Name

Primeiramente, formulei uma pasta nos arquivos temporários chamada `ftp-exploit`.

**Comando:** `mkdir -p /tmp/ftp-exploit`

Em seguida, criei a wordlist de usuário na mesma pasta listada acima através do editor Nano.

**Comando:** `nano /tmp/ftp-exploit/users.txt`

**Conteúdo:**

```txt
root
admin
administrator
user
msfadmin
```

2. Extraí as senhas da SecLists, uni com os usuários e apliquei *mangle* via John

Em sequência, gerei, com auxílio do Gemini, o script `generate-ftp-seclist.sh` para extrair as senhas da wordlist da SecLists, separá-las em um arquivo que inclui os nomes de usuário (`passwords-with-users.txt`) e aplicar as regras de *mangle* do John (`passwords-with-users-mangled.txt`).

O *mangle* é, essencialmente, uma tentativa de complexação de senha enquanto ainda se mantém alguma regra inteligível por um ser humano. É muito comum que as pessoas optem por senhas como `Joao1991` ao invés de apenas `Joao`, apesar de não aumentar suficientemente o nível de segurança.

**Script:** `generate-ftp-seclist.sh`

3. Explorei o FTP por meio do Medusa e registrei a contingência do `-C`

Durante os testes no Kali, o modo combo (`-C`) do Medusa v2.3 falhou com `FATAL: Invalid combo file format.` até mesmo em arquivos mínimos (`admin:admin`). Por isso, executei o ataque com `-U` e `-P` separadas, usando `users.txt` e a wordlist gerada pelo *mangle*, em 40 threads contra o Metasploitable, salvando a saída em `output.txt` via `tee` e depois filtrando com `grep`:

**Comando:** `medusa -h 10.0.2.15 -U /tmp/ftp-exploit/users.txt -P /tmp/ftp-exploit/passwords-with-users-mangled.txt -M ftp -t 40 | tee /tmp/ftp-exploit/output.txt`

**Filtro:** `grep -i "SUCCESS" /tmp/ftp-exploit/output.txt`

Isso ativa o Medusa na máquina Metasploitable com a wordlist customizada de usuários e a lista de senhas *mangled* (SecLists + usuários via John) sob 40 threads simultâneas, gravando o resultado completo em `output.txt` via `tee` para então buscar por `SUCCESS` no arquivo.

### 6.2. Resultados

Foram obtidos um total de 3 logins, como pode ser observado abaixo.

![alt text](images/ftp-results.png)

## 7. Explorando um formulário Web

Nesta etapa, o objetivo é avaliar a segurança de um formulário de autenticação HTTP POST utilizando o DVWA (Damn Vulnerable Web Application).

### 7.1. Descobrindo os campos a serem explorados

Por meio das ferramentas de desenvolvedor do Firefox, inspecionei o formulário de autenticação e identifiquei os campos submetidos por meio do método POST: `username`, `password` e `Login`.

Também foi necessário observar o comportamento das respostas HTTP, especialmente os redirecionamentos (código 302), além dos mecanismos de sessão e proteção CSRF.

### 7.2. Montando a wordlist e explorando o formulário Web

Para manter a mesma metodologia utilizada na exploração do FTP, reutilizei a estratégia de geração de senhas candidatas a partir de wordlists da SecLists, combinando-as com nomes de usuários personalizados e aplicando regras de *mangling* por meio do John the Ripper.

Assim, foram utilizados os usuários `root`, `admin`, `administrator`, `user` e `msfadmin`, juntamente com as senhas extraídas das wordlists web da SecLists.

1. **Criei a wordlist para Web Name**

Primeiramente, criei uma pasta nos arquivos temporários chamada `web-exploit`.

**Comando:**
`mkdir -p /tmp/web-exploit`

Em seguida, criei a wordlist de usuários utilizando o editor Nano.

**Comando:**
`nano /tmp/web-exploit/users.txt`

**Conteúdo:**

```txt
root
admin
administrator
user
msfadmin
```

2. **Extraí as senhas web da SecLists, uni com os usuários e apliquei *mangling* via John**

Em sequência, desenvolvi, com auxílio do Gemini, o script `generate-web-seclist.sh` para extrair senhas de wordlists web da SecLists, combiná-las com os nomes de usuários e aplicar as regras de *mangling* do John the Ripper.

O resultado foi organizado em dois arquivos:

- `passwords-with-users.txt`
- `passwords-with-users-mangled.txt`

**Script:** `generate-web-seclist.sh`

3. **Analisei a autenticação HTTP POST do DVWA por meio do Medusa**

Com as wordlists preparadas, iniciei a análise do formulário de autenticação do DVWA.

Durante os testes, identifiquei dificuldades relacionadas às respostas HTTP 302 (redirecionamentos), ao tratamento de cookies de sessão e à presença de mecanismos de proteção CSRF.

Essas características demonstraram que a autenticação web possui particularidades que não estão presentes em serviços como FTP, exigindo uma análise mais cuidadosa da estrutura das requisições e das respostas do servidor.

## 8. Explorando uma rede com serviço SMB

SMB é um protocolo de camada de aplicação criado pela Microsoft para permitir o compartilhamento de arquivos, impressoras e recursos entre computadores.

Ao contrário do FTP e do form web em POST, esse ataque será realizado com password spraying ao invés de brute force. Isso é, ao invés de realizarmos um produto cartesiano entre usuário e senha, distribuímos várias tentativas de login entre vários usuários usando logins fracos.

Ou seja, aproveitamos da fraqueza humana durante a criação de senhas.

### 8.1. Enumerando no SMB vulnerável

Primeiramente, precisamos enumerar informações com técnicas de enumeração, as quais são fornecidas pelo comando `enum4linux`. Dessa forma, executei o seguinte comando:

`enum4linux -a 10.0.2.15`

E consegui obter inúmeras informações acerca do SMB no host vulnerável. Dentre as mais interessantes estão os nomes dos usuários da máquina vulnerável.

![alt text](images/smb-enum.png)

### 8.2. Realizando password spraying na máquina

Obtidos os usuários listados, colocamos eles em uma wordlist e, em outra, senhas comuns, sendo elas, nesse pequeno teste:

1. password
2. 123456
3. welcome123456
4. admin

Em seguida, executei o comando

`medusa -h 10.0.2.15 -U /tmp/smb-exploit/users.txt -P /tmp/smb-exploit/pass.txt -M smbnt -t 2 -T 100`

O que, apesar de não retornar nenhum resultado positivo, executou o password spraying com sucesso em todos os usuários.

![alt text](images/smb-spraying.png)

Na máquina vulnerável, a maioria dos serviços com user `msfadmin` tem senha `msfadmin`, assim podemos acessar o SMB Client, sendo um ótimo exemplo de senha vulnerável.

## 9. Mitigações

### 9.1. FTP

Para evitar esse tipo de exploração no FTP, o principal é não deixar o serviço aberto sem um controle rígido. Em ambiente real, o ideal é desativar o FTP comum, que manda credenciais em texto puro, e trocar por SFTP ou FTPS. Também é importante bloquear qualquer acesso anônimo e remover contas padrão ou desnecessárias, como `msfadmin` fora de laboratório. No quesito credenciais, nada de senha padrão ou variação óbvia como `Joao1991`, dando preferência ao uso de senhas longas e complexas geradas por um gerenciador de alta entropia. Além disso, aplicar *rate limit* ou ferramentas como *fail2ban* ajuda a barrar força bruta, enquanto um firewall ou rede interna garante que a porta 21 fique acessível apenas aos hosts que realmente precisam.

### 9.2. Formulário Web (HTTP POST / DVWA)

No caso de autenticação web, a mitigação passa tanto por defesa da aplicação quanto por controle de acesso. O uso de HTTPS obrigatório protege o envio de `username`, `password` e cookies de sessão contra interceptação. Para dificultar ataques automatizados, é essencial manter tokens anti-CSRF bem validados, usar CAPTCHA ou MFA onde fizer sentido e aplicar *rate limiting* com bloqueio temporário após falhas repetidas. Também é necessário tratar sessões e redirecionamentos com segurança, configurando cookies com `HttpOnly`, `Secure` e `SameSite` e validando bem os fluxos de login (como as respostas 302). Por fim, bloquear senhas comuns de wordlist e incentivar senhas longas com gerenciador reduz bastante o risco de invasão.

### 9.3. SMB

Como o SMB costuma expor bastante informação na enumeração e sofre com *password spraying*, o primeiro passo é restringir consultas anônimas ou excessivas, como as que o `enum4linux` aproveita, e revisar bem as permissões de compartilhamento. Para evitar *password spraying*, vale usar *account lockout* calibrado para não gerar indisponibilidade fácil, manter alertas para várias falhas em contas diferentes e aplicar políticas que impeçam senhas fracas como `123456` ou `password`. No nível de rede, não se deve expor as portas `139` e `445` fora de uma rede confiável, segmentando bem o acesso ao servidor de arquivos, além de manter o serviço atualizado e desativar versões legadas ou inseguras do protocolo.