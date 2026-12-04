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

| PSeInt | Raptor |
|---|---|
| `Algoritmo ... FinAlgoritmo` | subchart `main` (Start/End) |
| `Definir x Como Entero/Real/Caracter/Logico` | asignacion inicial `x:=0 / 0.0 / "" / true` |
| `Escribir a, b, c` | `PUT "a" + b + "c"` (expresion concatenada con `+`) |
| `Escribir ... Sin Saltar` | PUT sin salto de linea (`_new_line=False`) |
| `Escribir ...` seguido de `Leer x` | **GET con prompt-expresion** (`_input_expression=True`): literales citados y variables concatenadas con `+`; RAPTOR **evalua** el prompt al mostrar el dialogo (p. ej. `"Ingrese el " + i + "° = "` muestra `Ingrese el 1° =`) |
| `x <- expr` / `x = expr` | `x:=expr`; si la expresion es booleana se genera un Selection `Verdadero/Falso` |
| `Si flag Entonces` (condicion booleana simple) | `flag = true` |
| `Si/SiNo/FinSi` | Selection (Yes/No) |
| `Mientras c Hacer` | Loop con test arriba, salida `not (c)` |
| `Repetir ... Hasta Que c` | Loop con test abajo (cuerpo antes del test) |
| `Para i<-a Hasta b [Con Paso p]` | `i:=a` + Loop (salida `i > b`, o `i < b` con paso negativo) + incremento al final del cuerpo |
| `Segun x Hacer ... De Otro Modo` | cadena de Selection anidados |
| `SubProceso n(p...)` / `SubProceso r <- n(p...)` | tab de procedimiento + `Call`; **direcciones analizadas automaticamente**: lee y escribe -> `in out`, solo escribe -> `out`, solo lee -> `in` (los literales solo pueden ir a parametros `in`) |
| `Dimension v[n]` / `mat[f,c]` | arrays de Raptor `v[i]`, `mat[f,c]` (2D **nativo** segun doc oficial; se omiten: Raptor crea los arrays con la primera asignacion/GET) |
| comentarios `//` iniciales | CommentBox verde junto al Start |
| `Mostrar` / `Imprimir` | alias de `Escribir` |
| `Escribir ... Sin Bajar` | alias de `Sin Saltar` |
| `Escribir a " texto" x` (args separados por espacios) | PUT con argumentos separados por yuxtaposicion |
| `Limpiar Pantalla` / `Borrar Pantalla` | omitido con aviso (RAPTOR no limpia consola) |
| `Esperar Tecla` / `Esperar N Segundos` | omitido con aviso |
| `Para i Desde a Hasta b` | forma flexible de `Para i <- a Hasta b` |
| `Para cada elemento de A Hacer` | loop indexado con `elemento:=A[idx]` antes del cuerpo y `A[idx]:=elemento` al final (escritura de vuelta, semantica PSeInt) |
| `Funcion Nombre` (sin parentesis) | subproceso sin retorno ni parametros |
| `Saludar` (llamada sin parentesis) | `Call Saludar()` |
| `x por referencia` en parametros | se analiza el uso real: `in`/`out`/`in out` |
| `Si cond Entonces acc` (en una linea) | Selection con la accion dentro |
| `Entonces acc` en linea propia | se une al cuerpo del `Si` |
| `Fin Si` / `Fin Para` / `Fin Segun` (con espacio) | igual que `Finsi`/`Finpara`/`Finsegun` |
| `Leer a b c` (sin comas) | varios GET |
| operadores `~` `&` `|` | `not` / `and` / `or` |
| `a Es Mayor/Menor (o Igual) Que b` | `a > / < / >= / <= b` |
| `n Es Par / Impar` | `(n mod 2) = 0 / <> 0` |
| `b Es Multiplo De i` | `(b mod i) = 0` |
| `c Es Entero / Real / Positivo / Negativo` | `(c = floor(c))` / `<>` / `> 0` / `< 0` |
| `Segun` con etiquetas multiples o negativas (`-1,-5:`) | condicion `x = -1 or x = -5` en la cadena de Selection |
| `Leer` dentro de subprocesos, `Definir` locales | init local del subproceso (no contaminan el main) |

Funciones (verificado contra la ayuda oficial de PSeInt y la doc de RAPTOR 2016):
`RC/RAIZ->sqrt, ABS->abs, LN->log, EXP->e^(x), SEN/COS/TAN->sin/cos/tan,
ASEN/ASIN->arcsin, ACOS->arccos, ATAN(x)->arctan(x,1) (la firma oficial es arctan(y,x)),
TRUNC->floor (aviso: hacia cero, difiere con negativos), REDON->floor(x+0.5),
AZAR(n)->floor(n*random), ALEATORIO(a,b)->floor((b-a+1)*random)+a,
LONGITUD->Length_Of, CONCATENAR->+, MAYUSCULAS/MINUSCULAS->sin equivalente
(aviso; el patron de comparacion lo resuelve), SUBCADENA->aviso (no hay
left/right en RAPTOR: usar bucle con s[i]), CONVERTIRANUMERO/ATEXTO->aviso,
MAXIMO/MINIMO->max/min, ASCII->To_ASCII, CARACTER->To_Character, PI->pi`.
Consultas de tipo RAPTOR disponibles por nombre: `Is_Number, Is_String,
Is_Character, Is_Array, Is_2D_Array`.

Caso especial: `Minusculas(v) = "s"` (comillas simples o dobles) -> `(v = "s" or v = "S")`
(Raptor 2016 no tiene to_lower).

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
