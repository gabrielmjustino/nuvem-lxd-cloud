# Projeto Final – Nuvem privada com LXD

Equipe: 1 · Integrantes: Vinicius costa(0179649) , Gabriel Morais Justino(01806064), Henrique Gomes Gonzaga Diniz (01796760), Pedro ferreira da rocha falcão(01830497)
 · **Serviço escolhido: Trilha B API+PostgreSQL

## Arquitetura
```
Notebook --> VM cloud-lab (host LXD)  portas 8081 (http→redireciona) e 8444 (https)
                 | [dispositivo proxy do LXD]
 net-prod 10.10.10.0/24:  proxy(.10 nginx+TLS) -> app(.11) -> db(.12)
 net-dev  10.10.20.0/24:  dev-proxy(.10) dev-app(.11) dev-db(.12)   (portas 8082/8445)
 Storage: pool-final (dir) -> vol-db (+ vol-uploads | vol-dados + vol-config)
```

## Reprodução em uma VM nova
```bash
git clone <repo> && cd projeto-final
cp .env.example .env && nano .env        # EQUIPE, TRILHA (A/B/C), senhas (sem / nem &)
./scripts/00-preparacao.sh               # Fase 0 (teste de VM leve + projeto)
ENV=prod ./scripts/deploy.sh             # Fases 1-3 e TLS (rede, storage, perfis, 3 camadas)
ENV=dev  ./scripts/deploy.sh             # cópia em DEV (https://<IP>:8445)
./scripts/isolamento.sh                  # Fase 4 (ACLs + testes)
./scripts/acesso.sh                      # Fase 5 (admin/operador)
./scripts/tls-evidencia.sh               # Fase 5 (evidência do certificado)
./scripts/persistencia.sh db             # Fase 3.5 (e "app" nas trilhas A/C)
./scripts/snapshots.sh criar|restaurar|backup|importar|agendar   # Fase 6
./scripts/monitor.sh  e  ./scripts/limites.sh                    # Fase 8
ENV=prod ./scripts/destroy.sh --volumes  # derruba tudo (teste de reprodutibilidade)
```
Importe `conf/tls/ca.crt` como autoridade confiável no navegador para o cadeado aparecer.
Admin do Nextcloud: usuário `admin`, senha `ADMIN_PASS` do `.env`.

## Restauração (testada)
1. `./scripts/snapshots.sh criar` (snapshot de instância e de volumes).
2. Simular desastre: apagar post / tarefas / arquivos.
3. `./scripts/snapshots.sh restaurar` (para db/app, restaura volumes, religa).
4. Conferir que o conteúdo voltou.
5. Backup em arquivo: `./scripts/snapshots.sh backup`; reimportar com `importar`.

## Segredos
Senhas ficam só no `.env`; chaves em `conf/tls/`. Ambos estão no `.gitignore`.

##Organização dos perfis
Os perfis ficam em profiles/: perfil-base.yaml e perfil-proxy.yaml são comuns, e profiles/trilha-a|b|c/ guarda perfil-app.yaml e perfil-db.yaml de cada trilha. O deploy.sh escolhe a pasta pela variável TRILHA do .env Nessa entrega foi utilizada a Trilha B

##Limitações
Sem /dev/kvm na vm o windows usa o hiper-v e o virtual box nao oferece virtualizacao aninhada entao e vm leve n foi criada

o lxc import da instancia db exportada falhou. O volume vol-db foi importado com sucesso
