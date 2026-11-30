# Relatório Técnico – Nuvem privada com LXD (Trilha __)

Equipe __ · Curso: Análise e Desenvolvimento de Sistemas · UNINASSAU

## 1. Arquitetura
Inserir diagrama (o do README, ajustado) e a tabela:

| Instância | Rede | IP | Papel | Volume |
|---|---|---|---|---|
| proxy | net-prod | 10.10.10.10 | nginx, TLS, único publicado (8081/8444) | – |
| app | net-prod | 10.10.10.11 | aplicação da trilha | vol-uploads / vol-dados + vol-config / – |
| db | net-prod | 10.10.10.12 | MariaDB ou PostgreSQL | vol-db |
| dev-* | net-dev | 10.10.20.10–12 | cópia de desenvolvimento (8082/8445) | dev-vol-* |

## 2. Decisões de projeto
- **Containers para as três camadas:** compartilham o kernel do host, sobem em segundos e usam pouca memória; o serviço não exige isolamento de kernel. A VM leve (QEMU/KVM) foi testada na Fase 0 (kernel próprio) e seria preferível para cargas que exigem isolamento forte ou kernel distinto.
- **Pool `dir`:** funciona em qualquer VM (inclusive com virtualização aninhada), sem exigir disco ou ZFS/Btrfs dedicados. Limitação: snapshots são cópias completas, sem copy-on-write.
- **Volumes separados das instâncias:** têm ciclo de vida independente, e por isso os dados sobrevivem à destruição de db/app.
- **Duas redes (bridges) com NAT e ACLs:** PROD e DEV isoladas entre si; NAT dá saída para instalar pacotes sem expor as instâncias.
- **Só o proxy publicado:** o banco e a aplicação não têm dispositivo `proxy`; a superfície de ataque externa é apenas 8081/8444.
- **Perfis (base + papel) e cloud-init:** configuração reutilizável e declarativa; limites de CPU/memória no perfil base.
- **Projeto LXD + certificados restritos:** o operador só enxerga `final-equipe<N>`.

## 3. Comparação LXD × OpenStack × CloudStack
| Função | LXD (este projeto) | OpenStack | CloudStack |
|---|---|---|---|
| Computação | instâncias (container/VM), perfis com limites | Nova (flavors) | Compute offerings, hosts KVM/etc. |
| Rede | bridges, ACLs, dispositivo proxy | Neutron (redes, security groups, floating IP) | Redes isoladas/compartilhadas, VR, firewall/NAT |
| Armazenamento | pools e volumes (`dir`) | Cinder (blocos), Swift (objetos) | Primary/Secondary storage, disk offerings |
| Identidade e acesso | certificados de confiança, `--restricted --projects` | Keystone (usuários, projetos, papéis) | Accounts, domains, roles |
| Imagens | `ubuntu:24.04` (remote de imagens) | Glance | Templates/ISOs |
| Automação | cloud-init + `deploy.sh` | Heat, Terraform | Templates de infra/CloudMonkey/Terraform |
| Snapshots/backup | `lxc snapshot`, `export` | Cinder snapshots/backups | Snapshots de volume/VM |
| Escala/HA | nó único (cluster possível) | multi-nó, HA | multi-zona, HA |

## 4. Evidências
Organizar por fase os arquivos de `docs/evidencias/` e os prints do navegador (Fases 0 a 8).
Colar aqui os prints/saídas: versão e memória, VM leve, redes, pool, serviço no ar, persistência (antes/depois), ALCANCOU × BLOQUEADO, portas externas, operador permitido/negado, cadeado e certificado, snapshots e restauração (3 momentos), backup, `lxc list` PROD+DEV, monitor e limites.

## 5. Operação
Restauração e reprodução do ambiente: ver README (seções "Reprodução" e "Restauração").

## 6. Limitações e melhorias
Nó único (sem alta disponibilidade/cluster); segredos em arquivo `.env` (usar vault/secret manager); CA própria sem renovação automática; pool `dir` sem copy-on-write; monitoramento básico (usar Prometheus + Grafana via `/1.0/metrics`); aplicação sem salts únicos no WordPress e sem backup automático fora da VM.

## 7. Demonstração (15 min)
0–2 arquitetura e `lxc list` · 2–5 HTTPS · 5–8 derrubar db e provar persistência · 8–11 snapshot/restauração · 11–13 isolamento · 13–15 `deploy.sh` e `monitor.sh`.
