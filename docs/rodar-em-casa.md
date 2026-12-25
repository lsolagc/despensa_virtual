# Rodar a Despensa em casa

Guia para deixar o app rodando no PC de casa com Docker e abri-lo no celular Android pelo Tailscale, com HTTPS. O HTTPS é obrigatório para a câmera ao vivo funcionar no navegador (ADR 0001).

No fim você terá:

- o app rodando no PC, sozinho, sempre que o Docker Desktop estiver aberto;
- um endereço como `https://despensa.seu-tailnet.ts.net` que abre no celular em casa e na rua (no 4G também);
- os dados (bancos SQLite, fotos, a chave secreta do app e as chaves das notificações) num volume do Docker chamado `despensa_storage`, que você pode copiar como backup.

Ninguém fora da sua rede Tailscale consegue abrir o app. A porta 3000 só aceita conexões do próprio PC, e o Tailscale é quem leva o celular até ela.

Leva uns 30 minutos na primeira vez. Os comandos são para o **PowerShell** do Windows.

## 1. Preparar o PC

1. Instale o [Docker Desktop para Windows](https://docs.docker.com/desktop/setup/install/windows-install/) (grátis para uso pessoal). Aceite usar o WSL 2 quando ele pedir e reinicie se for preciso.
2. No Docker Desktop, abra **Settings > General** e marque **Start Docker Desktop when you sign in to your computer**. Assim o app volta sozinho depois de reiniciar o PC.
3. Instale o [Git para Windows](https://git-scm.com/download/win), se ainda não tiver.
4. Para o celular achar o app, o PC precisa estar ligado. Em **Configurações > Sistema > Energia**, deixe o PC sem suspender quando estiver na tomada.

## 2. Subir o app

```powershell
cd ~
git clone https://github.com/lsolagc/despensa_virtual.git
cd despensa_virtual
docker compose up -d --build
```

A primeira vez demora alguns minutos (baixa o Ruby e monta a imagem). Quando terminar, confira:

```powershell
docker compose ps
```

A coluna `STATUS` deve mostrar `Up ... (healthy)`. Abra http://localhost:3000 no navegador do PC: a tela inicial da Despensa deve aparecer.

> Se a porta 3000 já estiver em uso por outro programa, escolha outra: `$env:DESPENSA_PORT=3001; docker compose up -d` e use essa porta no passo 3.

## 3. Ligar o Tailscale no PC

1. Crie uma conta e instale o Tailscale no PC: [tailscale.com/download/windows](https://tailscale.com/download/windows). Entre com a conta que preferir (Google, Microsoft, GitHub...). O plano gratuito basta.
2. Opcional, mas deixa o endereço mais bonito: no [painel de máquinas](https://login.tailscale.com/admin/machines), clique nos três pontinhos do PC, **Edit machine name...**, e troque para `despensa`. O nome da máquina vira o começo do endereço.
3. Abra a [página de DNS do painel](https://login.tailscale.com/admin/dns):
   - deixe **MagicDNS** ligado (já vem ligado em contas novas);
   - em **HTTPS Certificates**, clique em **Enable HTTPS** e confirme.

   Aviso do próprio Tailscale: o nome da máquina e o nome do seu tailnet ficam registrados num log público de certificados. Não use nada pessoal no nome da máquina.
4. No PowerShell (não precisa ser como administrador):

   ```powershell
   tailscale serve --bg localhost:3000
   ```

   Ele mostra o endereço, algo como `https://despensa.seu-tailnet.ts.net/`. Anote. O `--bg` faz a configuração ficar valendo mesmo depois de reiniciar o PC.
5. Para conferir depois: `tailscale serve status`.

## 4. Abrir no celular

1. Instale o [Tailscale na Play Store](https://play.google.com/store/apps/details?id=com.tailscale.ipn) e entre com a **mesma conta** do PC. Ative a conexão quando ele pedir para criar a VPN.
2. No Chrome do celular, abra o endereço do passo 3 (`https://despensa.seu-tailnet.ts.net`). A primeira abertura pode levar alguns segundos enquanto o certificado é emitido.
3. Teste a câmera: na tela inicial, toque em **Ler com a câmera** e permita o uso da câmera. A imagem ao vivo deve aparecer com uma moldura; ao encaixar um código de barras nela, o app busca o produto.
4. Instale o app: no menu do Chrome (os três pontinhos), toque em **Instalar app** (em algumas versões aparece como **Adicionar à tela inicial > Instalar**). A Despensa ganha um ícone verde na tela inicial e abre em tela cheia, como um app. Segurando o ícone aparece o atalho **Lista de compras**.

Na rua, basta o Tailscale estar ativo no celular e o PC estar ligado em casa.

### Sem sinal no mercado

O celular guarda a última versão da lista de compras. Se ele não alcançar o PC de casa (sem sinal, Tailscale desligado ou PC desligado), a tela **Lista** mostra essa cópia só para leitura, com o aviso "Sem conexão. Lista da última sincronização: ..." e a data e hora em que ela foi atualizada. As outras telas mostram um aviso de que estão sem conexão.

A cópia se atualiza sozinha sempre que você abre a lista com conexão e depois de qualquer mudança feita no app (marcar comprado, dar entrada, dar baixa...). Para garantir a lista mais recente, abra a tela **Lista** antes de sair de casa. Marcar itens como comprados só funciona com conexão.

## Lembrete de mercado

Uma vez por semana, no dia e horário que você escolher, o celular recebe uma notificação dizendo quantos itens há na lista de compras. Tocar nela abre a lista. Se a lista estiver vazia (ou tudo já estiver marcado como comprado), não chega nada naquela semana.

1. No celular, abra a Despensa pelo endereço do Tailscale (`https://...ts.net`). Pelo IP do PC as notificações não funcionam.
2. Toque em **Ajustes**, escolha o **Dia do lembrete** e o **Horário do lembrete** e toque em **Salvar ajustes**. Vem configurado para sábado às 09:00.
3. Ainda em **Ajustes**, toque em **Ativar lembrete neste celular** e permita as notificações quando o Chrome perguntar. A tela passa a mostrar "1 aparelho recebe o lembrete."

Para parar de receber, toque em **Desativar neste celular** na mesma tela.

O PC precisa estar ligado para mandar o lembrete. Se ele estiver desligado no horário, o lembrete sai quando ele ligar, desde que ainda seja o mesmo dia. Mudar o dia ou o horário depois que o lembrete da semana já saiu só vale a partir da semana seguinte: nunca chegam dois na mesma semana.

As notificações passam pelo serviço de push do Google, que só entrega a mensagem ao celular: o conteúdo vai criptografado e o Google não consegue lê-lo.

## Atualizar o app

Quando houver mudanças novas no repositório:

```powershell
cd ~\despensa_virtual
git pull
docker compose up -d --build
```

Os dados ficam no volume e não são apagados ao reconstruir.

## Backup

Tudo que importa está no volume `despensa_storage`: os bancos SQLite, as fotos dos produtos, a chave secreta e as chaves das notificações (sem elas, o celular precisaria ativar o lembrete de novo). Para copiar com segurança, pare o app antes (assim o SQLite não está no meio de uma escrita):

```powershell
cd ~\despensa_virtual
docker compose stop
docker run --rm -v despensa_storage:/data -v "${PWD}:/backup" alpine tar czf "/backup/despensa-$(Get-Date -Format yyyy-MM-dd).tar.gz" -C /data .
docker compose start
```

Isso cria um arquivo como `despensa-2026-12-21.tar.gz` na pasta do projeto. Guarde uma cópia fora do PC (pendrive, Google Drive...). O arquivo não vai para o Git.

### Restaurar um backup

Isto **apaga os dados atuais** e coloca os do backup no lugar:

```powershell
cd ~\despensa_virtual
docker compose down
docker volume rm despensa_storage
docker run --rm -v despensa_storage:/data -v "${PWD}:/backup" alpine tar xzf /backup/despensa-2026-12-21.tar.gz -C /data
docker compose up -d
```

Troque `despensa-2026-12-21.tar.gz` pelo nome do seu arquivo. O mesmo backup serve para mudar o app de máquina, por exemplo para um Raspberry Pi.

## Problemas comuns

- **`exec /rails/bin/docker-entrypoint: no such file or directory`** ao subir: o Git converteu as quebras de linha para o formato do Windows. O repositório já pede para não fazer isso (`.gitattributes`), mas um clone antigo pode estar assim. Clone de novo, ou rode `git rm --cached -r . ; git reset --hard` dentro da pasta.
- **A câmera não abre no celular**: confira se o endereço começa com `https://` e termina em `.ts.net`. Pelo IP do PC (`http://192.168...`) o navegador bloqueia a câmera.
- **O celular não encontra o endereço**: o Tailscale do celular está ativo e na mesma conta? O PC está ligado, com o Docker Desktop aberto? `tailscale serve status` no PC ainda mostra o endereço?
- **O lembrete não chega**: em **Ajustes**, a tela diz "1 aparelho recebe o lembrete."? No Android, confira em **Configurações > Apps > Chrome > Notificações** (ou no app Despensa instalado) se as notificações estão permitidas. Se a lista estava vazia no horário, o lembrete daquela semana não sai.
- **Ver o que o app está registrando**: `docker compose logs -f web`.

## Mais tarde: Raspberry Pi

A imagem funciona em arm64 (Raspberry Pi 4 ou 5 com Raspberry Pi OS 64 bits). Os passos são os mesmos, trocando o Windows pelo Linux:

```sh
curl -fsSL https://get.docker.com | sh
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up
git clone https://github.com/lsolagc/despensa_virtual.git && cd despensa_virtual
sudo docker compose up -d --build
sudo tailscale serve --bg localhost:3000
```

Para levar os dados do PC, faça um backup no PC e restaure no Pi (no Linux, use `$(pwd)` no lugar de `${PWD}` e `$(date +%F)` no lugar de `$(Get-Date -Format yyyy-MM-dd)`).
