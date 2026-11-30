# VBUS das portas USB-A da Cubie A7A (issue #22, achado 0009)

- `cubie-a7a-usb-vbus.dts-frag`: o fragmento LAB que foi testado na placa (entrada `teste-usbvbus`,
  30/11/2026, 4 portas USB-A ok).
- `0001-arm64-dts-allwinner-sun60i-a733-cubie-a7a-enable-USB.patch`: a mesma mudança em formato
  upstream (inglês). Revisado pelo `checkpatch --strict` e pelo `dtbs_check`.
  - **Base:** base B (patches 0001–0006) + séries do Alastair D'Silva de PCIe
    (`20261125062948.1234677-1-alastair@d-silva.org`), USB 3.0 (`20261127073231.1776847-1-…`, sem o
    7/11) e USB 2.0 host (`20261127100808.2292229-1-alastair@d-silva.org`, que cria `usbphy`,
    `ehci1`, `ohci1`). Worktree `../wt/vbus`, branch `t22/usb-vbus` (commit 7b4d1f048).
  - Para compilar foi preciso um commit LAB que troca `&serdes_syscon` por `&serdes` no dtsi (as
    séries de USB 3.0 e PCIe usam nomes diferentes). Ele não faz parte do patch.
  - `checkpatch --strict`: só o aviso e o erro esperados do `Assisted-by`.
  - `dtbs_check`: 2 avisos que já existiam antes (schemas do combophy0 e do serdes-syscon, das
    séries do Alastair). Nenhum aviso novo.
  - O DTB gerado difere do DTB testado só nas partes LAB (reguladores do Wi-Fi, DWC3/combophy);
    a parte de VBUS é idêntica (diff normalizado).
  - Sem o LAB do DWC3, as portas atrás do hub (USB-A de cima e J4) não enumeram na árvore limpa:
    o DWC3 ainda depende dos hacks do achado 0008. O patch descreve o hardware certo mesmo assim.
- `Signed-off-by`: o do humano, adicionado a pedido dele em 30/11/2026. **Revisar antes de enviar.**
  Envio para as listas = gate humano (nenhum agente envia).

## Revisão do PR #24 (30/11/2026)

- Mensagem corrigida (`../wt/vbus` @ 3acef6f20): o teste foi num kernel LAB que também liga o DWC3;
  a dependência da série USB 2.0 host do Alastair D'Silva está declarada abaixo do `---` do patch.
- Saída do `dtbs_check` antes/depois em `dtbs_check.txt` (os 2 avisos já existiam).
