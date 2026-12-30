# ANDROID CAVERN — DOCUMENTO DE BALANCEAMENTO

**Versão:** `v1.23.0` | **Última revisão:** Etapa 23

---

## 1. Economia Separada (Zero Conflito entre Sistemas)

| Recurso | Origem | Uso | Regra de Proteção |
| :--- | :--- | :--- | :--- |
| **Moedas da Campanha** | Fases, relíquias, desafios e missões *(baús e blocos artificiais removidos na v1.23.0)* | `15` → Evolução da **Kyra** *(quando ativada)*; `25/50` → Evolução natural do Protagonista; `75` → Bônus; `100` → `+1 vida extra` | Nunca descontadas por compras na Loja; bloqueadas em modo Treino/Revanche |
| **Cristais Energéticos (`24`)** | 8 por fase no Mundo 1 | Sobrecarga de Cristais (4+) reduzindo cooldown do Dash + Conquista 24/24 | 100% separados de Moedas e Relíquias |
| **Relíquias (`8`)** | 2 por mundo (exploração e barreiras) | Coleção no Diário + ressonância espiritual com Kyra + XP/Gemas | Coleta única persistida por `relic_id` |
| **Gemas de Expedição** | Level-up (`+10`), inimigos, segredos, baús, desafios, chefes | **Moeda exclusiva da Loja** (equipamentos, power-ups, tomos SP, cosméticos) | Carteira própria: comprar na loja nunca afeta vidas nem evolução |

## 2. Regra de Evolução & Kyra Opcional (Padrão `DESATIVADO`)

- **Padrão oficial (`v1.23.0`):** `MASCOTE KYRA` inicia **DESATIVADA** (`GameSettings.kyra_enabled = false`), alternável diretamente no **Menu Principal** (`MASCOTE KYRA: DESATIVADA / ATIVADA`) ou em **Progresso → Status**, com persistência automática.
- **Com Kyra ativa (`kyra_enabled = true`):**
  - Aos **15 moedas**, **Kyra** cresce fisicamente para a forma de Montaria de 9 caudas.
  - Recargas responsivas da Kyra (`v1.22.0`): **Bomba Bijuu = `1,2s`** (custo `18`) e **Super Bijuu = `3,5s`** (custo `40`).
  - O **protagonista permanece no tamanho físico normal (`1,0×`)** para não competir com a montaria; aos 25/50 moedas recebe **melhorias espirituais** (aura, defesa em cascata e sinergia).
- **Sem Kyra (`kyra_enabled = false`, padrão solo):**
  - Sem instância de `KyraPet`/`KyraHUD`/botões touch de Kyra; o protagonista evolui fisicamente ancorado nos pés: **Normal (`1,0×`) → Ampliada (`1,18×`, 25M) → Espiritual Avançada (`1,24×`, 50M)**.

## 3. Power-Ups & Tetos de Segurança

- **Máximo simultâneo:** `2` buffs temporários ativos (re-coleta renova o timer; ao pegar um 3º, substitui o de menor tempo restante).
- **Tetos globais de atributos:**
  - Velocidade combinada (montaria + power-up + habilidades + equipamento): cap `1,54×`.
  - Dano corpo a corpo contra **Chefes**: preservado rigorosamente (`1` por golpe base, garantindo integridade dos `9 HP` em 3 fases).
  - Cooldown global de projéteis inimigos/chefes: **≥ 3,0 segundos** por emissor (`ProjectileCooldown`).
  - Vidas máximas: **5** (com recuperação a cada 100 moedas apenas na campanha oficial).
  - Tomos de Habilidade na Loja: limite máximo de **3** compras.

## 4. Curva de Experiência & Dificuldades

- **Curva de XP (Níveis 1 a 50):** `XP_proximo = 60 + (nivel - 1) * 35` (Herói ganha `+1 SP` e `+10 Gemas` por nível; Kyra ganha `+1 SP` a cada 2 níveis).
- **Proteção Anti-Farming:** `granted_xp_sources` impede repetir XP da mesma relíquia, segredo, baú, missão ou desafio.

| Dificuldade | Vel. Inimigos | Escudo (Cap/Regen) | Invulnerabilidade | Regen Kyra | Bônus XP | Bônus Gemas |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Explorador** | `0,85×` | `1,25×` | `1,20×` | `1,20×` | `0,90×` | `0,90×` |
| **Normal** *(Padrão)* | `1,00×` | `1,00×` | `1,00×` | `1,00×` | `1,00×` | `1,00×` |
| **Veterano** | `1,18×` | `0,85×` | `0,78×` | `0,95×` | `1,35×` | `1,40×` |
