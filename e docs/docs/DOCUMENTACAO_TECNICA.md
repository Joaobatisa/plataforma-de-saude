# Documentação Técnica — Clínica Vida+

Documentação técnica detalhada do sistema **Clínica Vida+**, integrando o banco relacional
**MySQL / XAMPP** (`clinica_vida_plus`) ao backend modular em **Python**, com foco em
segurança, controle de acesso por perfil e chave, movimentação financeira, geolocalização,
backup em nuvem, contingência contra catástrofes e regras lógicas dos Passos 2 e 3.

---

## 1. Arquitetura do Backend em Python

A aplicação é organizada em módulos que espelham as responsabilidades do banco de dados
e das regras de negócio:

- **`config/database.py`**: gerencia a conexão com o MySQL (`clinica_vida_plus`), definindo
  parâmetros de conexão e `connection_timeout` para evitar bloqueios em caso de
  indisponibilidade do servidor.
- **`services/seguranca_service.py`**: gera e valida hashes de senha (`PBKDF2_SHA256` com
  `salt` aleatório e `hmac.compare_digest`), confere chaves de permissão ativas por perfil e
  grava auditoria em `log_acesso_restrito`.
- **`services/paciente_service.py`**: carrega e cadastra pacientes (com `latitude`,
  `longitude` e `id_convenio`), mantendo lista de dicionários em memória para calcular
  total, idade média, paciente mais novo e mais velho (Passo 2).
- **`services/clinica_service.py`**: implementa a avaliação booleana do Passo 3
  (Consulta Normal e Emergência), busca de médicos/especialidades com `LIMIT` e
  `MAX_EXECUTION_TIME`, formatação de data/hora (`DD/MM/YYYY` e `HH:MM`) e aviso de
  consulta próxima (até 60 minutos).
- **`services/prontuario_service.py`**: exige o perfil `MEDICO` e a chave
  `CHAVE_PRONTUARIO_MEDICO` para consultar `vw_prontuario_clinico_medico`.
- **`services/financeiro_service.py`**: exige o perfil `SECRETARIA` e a chave
  `CHAVE_FINANCEIRO_ENTRADA_SAIDA_SEC` para consultar
  `vw_relatorio_entrada_saida_pagamento` (`DINHEIRO`, `CARTAO` e `PIX`).
- **`services/backup_service.py`**: exige a chave `CHAVE_BACKUP_NUVEM_CATASTROFE` para
  registrar snapshots em `registro_backup_nuvem` e ocorrências críticas em
  `evento_contingencia_catastrofe`.
- **`main.py`**: menu interativo em linha de comando (CLI) para executar os fluxos do
  sistema e alternar perfis de teste (`MEDICO`, `SECRETARIA`, `ADMIN`).

---

## 2. Estrutura do Banco de Dados (`clinica_vida_plus`)

### Tabelas Principais

| Tabela | Finalidade | Destaques de Estrutura |
| :--- | :--- | :--- |
| `usuario` | Credenciais e perfis de acesso | `senha_hash`, `algoritmo_hash`, `salt_senha`, `custo_iteracoes`, `perfil` (`MEDICO`, `SECRETARIA`, `ADMIN`), `ativo` |
| `historico_senha_usuario` | Auditoria e histórico de senhas criptografadas | Registra alterações de senha com `senha_hash`, `salt_senha`, `custo_iteracoes` e `motivo_alteracao` |
| `chave_permissao` | Catálogo de chaves de autorização | `codigo_chave` único, `escopo_recurso`, `apenas_perfil_permitido`, `ativa` |
| `usuario_chave_permissao` | Vínculo entre usuário e chave | `token_chave_hash`, `concedida_em`, `expira_em`, `ativa` |
| `log_acesso_restrito` | Trilha de auditoria de acessos | Registra tentativas permitidas ou negadas com `id_usuario`, `codigo_chave`, `recurso_acessado` e `data_hora_evento` |
| `convenio` | Convênios e planos de saúde | `nome`, `codigo_ans`, `ativo` |
| `forma_pagamento` | Meios de pagamento | `DINHEIRO`, `CARTAO`, `PIX`, `CONVENIO` |
| `paciente` | Cadastro de pacientes e localização | `nome`, `cpf`, `data_nascimento`, `telefone`, `latitude`, `longitude`, `id_convenio` |
| `medico` | Corpo clínico | `id_usuario`, `nome`, `especialidade`, `crm`, `ativo` |
| `agenda_medico` | Disponibilidade de horários | `id_medico`, `data_agenda`, `hora_inicio`, `hora_fim`, `disponivel` |
| `agendamento` | Marcação de consultas | `data_consulta`, `hora_consulta`, `data_hora_agendamento` (gerada), `status_agendamento`, `valor_previsto` |
| `atendimento` | Registro clínico e evolução | Vinculado a `agendamento`, `paciente` e `medico` (`queixa_principal`, `evolucao_clinica`, `prescricao`, `cid_10`) |
| `exame` | Exames solicitados/realizados | `codigo_referencia`, `nome_exame`, `preco`, `data_solicitacao`, `status_exame` |
| `movimentacao_financeira` | Entradas e saídas financeiras | `tipo_movimentacao` (`ENTRADA` / `SAIDA`), `valor`, `data_movimentacao`, `hora_movimentacao`, `numero_comprovante` |
| `registro_backup_nuvem` | Controle de backups em nuvem | `tipo_gatilho`, `provedor_nuvem`, `bucket_ou_cofre`, `caminho_arquivo_remoto`, `hash_sha256`, `ponto_recuperacao_rpo_min` |
| `evento_contingencia_catastrofe` | Registro de falhas críticas e recuperação | `tipo_catastrofe`, `severidade`, `data_hora_ocorrencia`, `data_hora_recuperacao`, `modo_operacao_emergencia`, `acoes_executadas` |

### Views (`VIEW`s)

- **`vw_prontuario_clinico_medico`**: consolida dados de `atendimento`, `paciente` e
  `medico` com data/hora formatada (`%d/%m/%Y %H:%i`), `cid_10`, `queixa_principal`,
  `evolucao_clinica` e `prescricao`.
- **`vw_relatorio_entrada_saida_pagamento`**: agrupa `movimentacao_financeira` e
  `forma_pagamento` para `DINHEIRO`, `CARTAO` e `PIX`, calculando `total_entradas`,
  `total_saidas`, `saldo_liquido` e `qtd_lancamentos` por data e forma de pagamento.

### Tratamento de Data, Hora e Filtros (`WHERE` + `TIME` / `DATETIME`)

- **Termo correto:** utiliza-se a cláusula `WHERE` para filtrar registros em consultas SQL,
  combinada com tipos e funções de tempo (`DATE`, `TIME`, `DATETIME`, `DATE_FORMAT` e
  `TIMESTAMPDIFF`) — e não `wehere time` na criação das tabelas.
- **Definição na estrutura (`CREATE TABLE`):** datas e horários são armazenados em colunas
  nativas (`DATE`, `TIME`, `DATETIME`) para permitir ordenação cronológica, formatação
  (`%d/%m/%Y` e `%H:%i`) e cálculo de intervalos.
- **Filtro e aviso de consulta próxima (`SELECT ... WHERE`):** o `WHERE` filtra os
  registros relevantes (como agendamentos ativos), enquanto funções de tempo calculam os
  minutos restantes até o horário marcado para sinalizar consultas próximas (ex.: até 60
  minutos).

#### Registros em Print (Evidência da Seção)

- **Print 1 — Detalhe da seção `WHERE` + `TIME` / `DATETIME`:**
  `![Print 1 — Detalhe da seção WHERE + TIME / DATETIME](prints/print1_where_time.png)`
- **Print 2 — Posicionamento após `Views` e antes da `Seção 3`:**
  `![Print 2 — Posicionamento após Views e antes da Seção 3](prints/print2_views_where.png)`

---

## 3. Chaves de Permissão e Controle de Acesso

| Código da Chave | Perfil Permitido | Escopo / Recurso Protegido |
| :--- | :--- | :--- |
| `CHAVE_PRONTUARIO_MEDICO` | `MEDICO` | Leitura de prontuários clínicos (`vw_prontuario_clinico_medico`) |
| `CHAVE_FINANCEIRO_ENTRADA_SAIDA_SEC` | `SECRETARIA` | Relatório de entradas e saídas por Dinheiro, Cartão e PIX (`vw_relatorio_entrada_saida_pagamento`) |
| `CHAVE_BACKUP_NUVEM_CATASTROFE` | `ADMIN` | Registro de backups em nuvem e eventos de contingência (`registro_backup_nuvem` / `evento_contingencia_catastrofe`) |

Toda tentativa de acesso a esses recursos passa pela validação de usuário ativo, perfil
correspondente, chave ativa e não expirada, registrando o resultado em
`log_acesso_restrito`.

---

## 4. Regras Lógicas do Controle de Acesso (Passo 3)

Variáveis booleanas avaliadas na recepção:
- **A**: paciente tem agendamento marcado
- **B**: paciente está com documentos em dia (RG/CPF válidos)
- **C**: há médico disponível no horário
- **D**: paciente está em dia com pagamentos anteriores

Regras de liberação:
- **Consulta Normal**: `(A and B and C) or (B and C and D)`
- **Emergência**: `C and (B or D)`

---

## 5. Comandos de Versionamento no GitHub

### Primeiro envio (quando o repositório local ainda não está vinculado ao GitHub)
```bash
git init
git branch -M main
git add .
git commit -m "feat: estrutura inicial clinica vida+ com banco, python e documentacao"
git remote add origin [https://github.com/SEU_USUARIO/SEU_REPOSITORIO.git](https://github.com/SEU_USUARIO/SEU_REPOSITORIO.git)
git push -u origin main
