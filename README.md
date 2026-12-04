# <img src="logo.png" width="48" align="top" alt="psc2rap"/> psc2rap - PSeInt (.psc) a RAPTOR 2016 (.rap)

Convierte pseudocodigo de PSeInt en diagramas de flujo **reales** de RAPTOR 2016
(archivos `.rap` binarios) que se abren y **ejecutan** en RAPTOR 4.0.7.1: loops,
subcharts, arreglos 1D/2D, procedimientos con parametros in/out, prompts que
RAPTOR evalua al mostrar el dialogo.

Tambien acepta `.ext`: un JSON normalizado que genera el coordinador IA incluido.

## Instalar

**Linux / macOS**

```bash
curl -fsSL https://raw.githubusercontent.com/ZLostTK/Pseint2Rap/main/install.sh | bash
```

**Windows (PowerShell)**

```powershell
irm https://raw.githubusercontent.com/ZLostTK/Pseint2Rap/main/install.ps1 | iex
```

El instalador descarga el release mas reciente, crea los comandos `psc2rap` y
`pseint2rap` en tu PATH y deja todo listo. Reabre la terminal despues de instalar.

## Licencia

psc2rap es software de pago. Sin licencia el programa instala y muestra la
ayuda, pero no convierte.

| Plan | Precio | Duracion | Dispositivos |
|---|---|---|---|
| SEMESTRAL | $25 MXN | 183 dias | 3 |
| LIFETIME | $120 MXN | indefinida | 3 |

**Pide tu licencia por correo (anxerdev@gmail.com) o en el Discord de
AnxerShop: https://discord.com/invite/wbPPpcPfMS**

Recibes una clave `AXS-XXXX-XXXX-XXXX` y la activas:

```text
psc2rap --activate AXS-XXXX-XXXX-XXXX
```

- **3 dispositivos por clave**: `psc2rap --deactivate` libera el cupo al
  instante para mover la licencia a otra maquina.
- **Funciona sin internet**: la conversion es 100% local y la licencia se
  verifica en tu maquina; con conexion periódica se mantiene al dia sola.
- `psc2rap --license` muestra plan, vencimiento y dispositivo.

## Uso

```text
psc2rap <archivo> [-o salida.rap]     convertir un pseudocodigo
```

```text
Conversion
  programa.psc [-o salida.rap]      convertir un pseudocodigo a .rap
  programa.ext [-o salida.rap]      convertir un .ext del coordinador IA
  -l, --lote [carpeta]              convertir todos los .psc (a output/lote/)

Verificacion
  -c, --check <archivo|carpeta>     buscar bugs de origen en .psc
  -d, --dump <archivo.rap>          volcar la estructura interna del .rap

RAPTOR en vivo (requiere RAPTOR instalado; Wine en Linux)
  -r, --run <archivo.rap> [entradas...]   ejecutar con F5 y responder los dialogos
  -b, --barrido [dir]               abrir todos los .rap y detectar errores

Coordinador IA (modelo en el navegador, tu proveedor)
  -i, --ui                          abrir el coordinador en http://127.0.0.1:8612
  -e, --exam [n]                    examen de n escenarios con calificacion

Licencia
  --activate <clave>                activar tu clave en esta maquina
  --license                         estado: plan, vencimiento, dispositivo
  --deactivate                      liberar el cupo de esta maquina

Actualizacion
  -u, --update                      buscar actualizaciones
                                    (avisa solo si hay una nueva, 1 vez al dia)

Opciones
  -h, --help                        esta ayuda (tambien sin argumentos)
  -v, --version                     version
```

## Que traduce

- `Si/SiNo`, `Mientras`, `Repetir...Hasta Que`, `Para...Con Paso`,
  `Segun...De Otro Modo` (etiquetas multiples y negativas incluidas)
- `SubProceso` con retorno y parametros; **direcciones in/out analizadas
  automaticamente** por uso real
- `Dimension` 1D y 2D nativa de RAPTOR
- `Para cada elemento de A` con escritura de vuelta al arreglo
- Sintaxis flexible completa: `Mostrar/Imprimir` = `Escribir`,
  `a Es Mayor Que b`, `n Es Par`, `b Es Multiplo De i`, `Funcion Nombre` sin
  parentesis, llamadas sin parentesis, argumentos separados por espacios,
  `Leer a b c` sin comas, operadores `~ & |`
- Funciones: `RC, ABS, LN, EXP, SEN, COS, TAN, ASEN, ACOS, ATAN, TRUNC, REDON,
  AZAR, ALEATORIO, LONGITUD, CONCATENAR, MAXIMO, MINIMO, ASCII, CARACTER, PI`
  y consultas de tipo `Is_Number / Is_String / Is_Array`
- **Proteccion automatica con Is_Number**: detecta rangos de caracteres en los
  `Si` y reestructura con una variable temporal para evitar el error
  `Can't compare these values: NUMBER_KIND STRING_KIND` de RAPTOR
- `Escribir` seguido de `Leer` se fusiona en un GET con prompt-expresion que
  RAPTOR evalua (`"Ingrese el " + i + "° = "` muestra `Ingrese el 1° =`)

En el codigo fuente hay 22 ejemplos complejos (HARD-LEVEL) que convierten
todos: los que otros enfoques dejan tirados (`Funcion` sin parentesis,
`Para cada`, coloquial, `Segun` con etiquetas negativas).

## Coordinador IA opcional

`psc2rap -i` abre un asistente en tu navegador (`http://127.0.0.1:8612`) que
genera el `.ext` a partir de tu pseudocodigo con el modelo que tu elijas:
Groq, Google AI Studio, OpenRouter, Cerebras, Mistral o modelos locales
(Ollama, LM Studio, llama-server - autodetectados). El traductor revalida
todo lo que propone el modelo antes de convertir: el modelo propone, el
traductor dispone. Tu configuracion y claves viven solo en tu navegador.

## Actualizaciones

```text
psc2rap -u
```

```text
version actual: 2.1.0
version remota: 2.1.1
hay version nueva: 2.1.1 (tienes 2.1.0).
vuelve a ejecutar el instalador:
  curl -fsSL https://raw.githubusercontent.com/ZLostTK/Pseint2Rap/main/install.sh | bash
```

(En Windows el mismo mensaje indica `irm ... | iex`.) Ademas avisa solo, una
vez al dia, si existe una version nueva.

## Requisitos

- Conversion y coordinador: ninguno aparte (todo viene en el instalador;
  el coordinador usa `npm install` automatico si tienes Node, o avisa como
  activarlo)
- `-r` / `-barrido`: RAPTOR 2016 instalado (Wine en Linux)

## Soporte

Correo: **anxerdev@gmail.com** - Discord: **https://discord.com/invite/wbPPpcPfMS**
