<div align="center">

# 🎥 OBS Background Removal — GPU Edition

**Remova ou troque o fundo da sua câmera no OBS, sem tela verde, com a IA rodando na placa de vídeo.**

![Versão](https://img.shields.io/badge/vers%C3%A3o-1.4.1.1-2ea44f)
![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011%20x64-0078d4)
![GPU](https://img.shields.io/badge/GPU-DirectML-7b42bc)
![OBS](https://img.shields.io/badge/testado%20no-OBS%2033.0.3-302e31)
[![Licença](https://img.shields.io/badge/licen%C3%A7a-GPL--3.0--or--later-blue)](LICENSE)

[Novidades](#-o-que-mudou) · [Desempenho](#-desempenho-cpu-x-gpu) · [Instalação](#-instalação) · [Como usar](#-como-usar) · [Opções](#%EF%B8%8F-todas-as-opções) · [Problemas](#-resolvendo-problemas)

<img src="demo.gif" alt="Demonstração da remoção de fundo">

<sub>Demonstração do projeto original.</sub>

</div>

---

Fork desenvolvido por [**endrigocostaluiz**](https://github.com/endrigocostaluiz), baseado no
[obs-backgroundremoval 1.4.1](https://github.com/royshil/obs-backgroundremoval) de **Roy Shilkrot** e colaboradores.

## 🚀 O que mudou

Na 1.4.1 oficial para Windows, a lista **Dispositivo de Inferência** mostra só **CPU**: o pacote é compilado sem
nenhum suporte a GPU. Esta edição resolve isso e traz mais novidades.

| | Original 1.4.1 (Windows) | GPU Edition |
|---|:---:|:---:|
| IA na CPU | ✅ | ✅ |
| IA na placa de vídeo (DirectML) | ❌ | ✅ |
| Fundo transparente | ✅ | ✅ |
| Fundo desfocado | ✅ | ✅ |
| **Trocar o fundo por uma imagem**, direto no filtro | ❌ | ✅ |
| Aviso de atualização | ✅ | desativado¹ |

<sub>¹ Para uma versão oficial não ser instalada por cima desta sem você perceber.</sub>

### Por que DirectML?

- Usa o DirectX 12 do próprio Windows: **não precisa instalar CUDA** nem SDK de fabricante.
- Funciona, em princípio, com placas **NVIDIA, AMD e Intel** compatíveis com DirectX 12.
  Até agora foi testado apenas em NVIDIA.
- As DLLs ficam numa subpasta do plugin, sem mexer nos arquivos do OBS nem do Windows.

## 📊 Desempenho: CPU x GPU

Tempo de inferência por quadro (mediana), em ritmo de 60 FPS. A 60 FPS, cada quadro tem **16,67 ms**.

| Modelo | CPU (1 thread) | GPU DirectML | Uso de CPU por quadro (CPU → GPU) |
|---|---:|---:|---:|
| **MediaPipe** (recomendado) | 5,77 ms | **2,47 ms** | 6,17 → **0,86 ms** |
| Selfie Segmentation | 7,29 ms | **2,21 ms** | 8,88 → 1,74 ms |
| SINet | 22,07 ms | **2,86 ms** | 21,88 → 1,95 ms |
| PPHumanSeg | 20,83 ms | **2,75 ms** | 21,15 → 1,98 ms |
| Selfie Multiclass | 127,22 ms | **4,69 ms** | 126,41 → 2,63 ms |

Com o MediaPipe, a IA fica cerca de **2,3x mais rápida** e usa cerca de **7x menos CPU**.

> [!NOTE]
> Medido numa RTX 4080 SUPER com Ryzen 7 5800X3D, com o OBS fechado. Os números são **só da IA**, não do filtro
> inteiro nem do FPS final. Com um jogo ocupando a placa, ou em outro hardware, o resultado muda.
> Para medir no seu PC: `build-support\bench\run.ps1`.

### Como o filtro funciona

```mermaid
flowchart LR
    A[📷 Câmera] --> B[Cópia do quadro<br>para a memória]
    B --> C[🧠 IA<br><b>GPU DirectML</b> ou CPU]
    C --> D[Ajustes da máscara<br>CPU]
    D --> E[🖼️ Composição<br>GPU]
    E --> F[Transparente, desfocado<br>ou imagem]
```

## 📦 Instalação

Ainda não há instalador pronto para baixar: é preciso **compilar uma vez**. Os comandos abaixo fazem isso no
PowerShell.

### 1. Pré-requisitos

- Windows 10 ou 11 (x64) e placa de vídeo com DirectX 12
- [OBS Studio](https://obsproject.com/) (testado no 33.0.3)
- [Git](https://git-scm.com/download/win)
- Visual Studio 2022 Build Tools com C++:

```powershell
winget install Microsoft.VisualStudio.2022.BuildTools --override "--quiet --wait --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
```

### 2. Plugin oficial 1.4.1

Os modelos de IA vêm dele. Baixe `obs-backgroundremoval-1.4.1-windows-x64.zip` na
[página da versão 1.4.1](https://github.com/royshil/obs-backgroundremoval/releases/tag/1.4.1) e copie a pasta
`obs-backgroundremoval` para:

```
C:\ProgramData\obs-studio\plugins\
```

### 3. Código e dependências

Use um caminho curto, como `C:\obs-gpu`:

```powershell
mkdir C:\obs-gpu\deps; cd C:\obs-gpu
git clone https://github.com/endrigocostaluiz/obs-backgroundremoval-gpu.git

$ProgressPreference = 'SilentlyContinue'
$packages = @{
    ort        = 'https://www.nuget.org/api/v2/package/Microsoft.ML.OnnxRuntime.DirectML/1.24.4'
    directml   = 'https://www.nuget.org/api/v2/package/Microsoft.AI.DirectML/1.15.4'
    'obs-deps' = 'https://github.com/obsproject/obs-deps/releases/download/2025-07-11/windows-deps-2025-07-11-x64.zip'
}
foreach ($name in $packages.Keys) {
    Invoke-WebRequest $packages[$name] -OutFile "deps\$name.zip"
    Expand-Archive "deps\$name.zip" "deps\$name"
}
git clone --depth 1 --branch 31.1.1 https://github.com/obsproject/obs-studio.git deps\obs-studio
```

### 4. Compilar e instalar

Feche o OBS antes de instalar.

```powershell
cd C:\obs-gpu\obs-backgroundremoval-gpu
powershell -ExecutionPolicy Bypass -File build-support\build.ps1
powershell -ExecutionPolicy Bypass -File build-support\install.ps1
```

A primeira compilação demora mais, porque o OpenCV é baixado e compilado junto. O instalador guarda um backup
dos arquivos originais em `C:\obs-gpu\backup`.

### ↩️ Voltar ao plugin original

```powershell
powershell -ExecutionPolicy Bypass -File build-support\install.ps1 -Restore
```

## 🎬 Como usar

1. No OBS, clique com o botão direito na sua câmera → **Filtros**.
2. Em **Filtros de efeito**, clique em **+** → **Remoção de Fundo**.
3. Marque **Configurações Avançadas**.
4. Em **Dispositivo de Inferência**, escolha **GPU - DirectML**.

### Escolha o seu fundo

| Quero | Como |
|---|---|
| Fundo **transparente** (mostra o que está atrás na cena) | Desfoque em `0` e imagem desmarcada |
| Fundo **desfocado** | Aumente o fator de desfoque |
| Fundo com **imagem** | Marque **Usar imagem de fundo** e escolha um PNG, JPG ou BMP |

A imagem é recortada para cobrir o quadro, sem distorcer, e tem prioridade sobre o desfoque.

### ✨ Ajustes sugeridos para começar

| Opção | Valor |
|---|---|
| Modelo de segmentação | MediaPipe |
| Dispositivo de Inferência | GPU - DirectML |
| Calcular máscara a cada X quadro | 1 |
| Número de Threads CPU | 1 |
| Limiar | 0,50 |
| Mask expansion | 0 |
| Silhueta Suave | 0,50 |
| Silhueta desfocada | 0,10 |
| Temporal smooth factor | 0,85 |
| Skip image based on similarity? | desmarcado |

São um ponto de partida: iluminação e câmera mudam o resultado. Ajuste olhando o preview.

## ⚙️ Todas as opções

<details>
<summary><b>Filtro "Remoção de Fundo"</b></summary>

| Opção | O que faz |
|---|---|
| Stop filter when source is inactive | Pausa o filtro quando a fonte não está em uso |
| Ativar Limiar | Separa pessoa e fundo por um ponto de corte |
| Limiar | Quanto maior, mais área é tratada como fundo |
| Filtro de contorno | Descarta regiões pequenas da máscara |
| Silhueta Suave | Suaviza o contorno |
| Silhueta desfocada | Borra a transição entre pessoa e fundo |
| Mask expansion | Positivo aumenta a área da pessoa; negativo diminui |
| Dispositivo de Inferência | CPU ou **GPU - DirectML** |
| Calcular máscara a cada X quadro | Valores maiores economizam recursos, com a borda mais atrasada |
| Número de Threads CPU | Threads usadas pela IA |
| Modelo de segmentação | MediaPipe, SINet, Selfie Segmentation, Selfie Multiclass, PPHumanSeg, Robust Video Matting, TCMonoDepth |
| Temporal smooth factor | Mistura máscaras entre quadros para reduzir tremor |
| Skip image based on similarity? | Reaproveita a máscara se a imagem quase não mudou |
| Fator de desfoque | Intensidade do desfoque do fundo (0 a 20) |
| **Usar imagem de fundo** 🆕 | Troca o fundo por uma imagem sua |
| Ativar desfoque focal | Desfoque variável por ponto e profundidade de foco |

</details>

<details>
<summary><b>Filtro "Melhorar Retrato" (pouca luz)</b></summary>

Clareia a imagem em ambientes escuros. Modelos: TBEFN, URetinex-Net e Aprimoramento Guiado Semântico. A força do
efeito é ajustável, e a opção **GPU - DirectML** também aparece aqui (ainda não testada neste filtro).

</details>

## 🔧 Resolvendo problemas

| Sintoma | O que verificar |
|---|---|
| Não aparece **GPU - DirectML** | Marque **Configurações Avançadas**. No rodapé do filtro deve constar a versão `1.4.1.1` |
| Fundo preto em vez de transparente | É normal quando não há nada atrás da câmera na cena |
| A imagem não aparece | Confira se **Usar imagem de fundo** está marcado e se o arquivo ainda existe |
| Sobra fundo em volta de você | Aumente o **Limiar** e deixe **Mask expansion** em `0` |
| Voltou a aparecer só CPU | Uma reinstalação do plugin oficial sobrescreve esta versão. Rode o `install.ps1` de novo |

Os logs do OBS ficam em **Ajuda → Arquivos de log**. Procure por `obs-backgroundremoval`.

## 🙏 Créditos e licença

- Plugin original: [obs-backgroundremoval](https://github.com/royshil/obs-backgroundremoval), de
  [Roy Shilkrot](https://github.com/royshil), Kaito Udagawa e colaboradores.
  Se o plugin ajuda você, [apoie o autor original](https://github.com/sponsors/royshil) ❤️
- GPU DirectML, imagem de fundo e scripts de build (dezembro de 2026):
  [endrigocostaluiz](https://github.com/endrigocostaluiz).
- Inferência: [ONNX Runtime](https://onnxruntime.ai/) e
  [DirectML](https://github.com/microsoft/DirectML). Processamento de imagem: [OpenCV](https://opencv.org/).

Distribuído sob a licença [GPL-3.0-or-later](LICENSE), a mesma do original. Componentes e modelos têm licenças
próprias, indicadas em [LICENSES](LICENSES) e nos arquivos `.license`.
