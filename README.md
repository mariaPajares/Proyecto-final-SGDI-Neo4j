# Trabajo final SGDI: Neo4j

Con los datos de este repositorio se puede reproducir el entorno y los ejemplos de la presentación de clase: una instancia de Neo4j, un grafo de ejemplo y las consultas Cypher del trabajo.

## Requisitos

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) (o Docker Engine con Docker Compose) instalado y en ejecución.
- Los puertos `7474` y `7687` libres.

De esta forma no hace falta instalar Neo4j ni ninguna otra herramienta.

## Estructura del repositorio

```
.
├── docker-compose.yml          # Neo4j 2026.10.2 community
├── cypher/
│   └── crear_grafo.cypher      # Crea el grafo de ejemplo
├── presentacion.pdf            # Diapositivas de la presentación
└── README.md
```

## Para arrancar

1. Clona el repositorio y entra en la carpeta:

   ```bash
   git clone <URL-DEL-REPOSITORIO>
   cd <CARPETA-DEL-REPOSITORIO>
   ```

2. Arranca Neo4j (con Docker Desktop abierto):

   ```bash
   docker compose up -d
   ```

3. Espera a que esté listo. Puedes seguir el arranque con:

   ```bash
   docker compose logs -f neo4j
   ```

   Cuando aparezca que el servidor ha arrancado (Started), pulsa `Ctrl+C`; el contenedor sigue funcionando.

4. Abre el navegador de Neo4j en <http://localhost:7474> e inicia sesión con:

   - Usuario: `neo4j`
   - Contraseña: `sgdi12345`

## Comprobar que todo funciona

En la barra de consultas de Neo4j, ejecuta:

```cypher
RETURN gds.version();
RETURN apoc.version();
```

Ambas deben devolver un número de versión.

## Cargar el grafo de ejemplo

Desde una terminal, en la carpeta del repositorio:

```bash
docker exec sgdi_neo4j cypher-shell -u neo4j -p sgdi12345 -f /cypher/crear_grafo.cypher
```

El script borra los datos anteriores antes de crear el grafo, así que se puede ejecutar varias veces sin duplicar nodos.

## Visualizar el grafo

En el navegador de Neo4j (<http://localhost:7474>) ejecuta:

```cypher
MATCH (n)
OPTIONAL MATCH (n)-[r]->(m)
RETURN n, r, m;
```

Con esta consulta se mostrará el grafo completo (la vista gráfica aparece cuando la consulta devuelve nodos y relaciones, y se muestra una tabla si devuelve solo propiedades).

## Consultas del trabajo

### 1. Publicaciones de las personas a las que sigue 'b':

```cypher
MATCH (b:Usuario {nombre:'b'})-[:SIGUE]->(amigo)-[:PUBLICA]->(p:Publicacion)-[:TRATA_DE]->(t:Tema)
RETURN amigo.nombre AS autor, p.contenido AS publicacion, t.nombre AS tema, p.fecha AS fecha
ORDER BY p.fecha DESC;
```

Resultado esperado: dos filas, `d` (Deportes, 2026-12-04) y `c` (Libros, 2026-12-03).
El patrón se escribe como se dibuja el grafo, y recorre tres tipos de nodo sin ningún `JOIN`.
Si en vez de ver las columnas prefieres verlo dibujado en el navegador habría que devolver el camino completo con:

```cypher
MATCH p = (b:Usuario {nombre:'b'})-[:SIGUE]->(amigo)-[:PUBLICA]->(pub:Publicacion)-[:TRATA_DE]->(t:Tema)
RETURN p;
```

### 2. Que personas siguen las personas que sigue el usuario 'a':

```cypher
MATCH (a:Usuario {nombre:'a'})-[:SIGUE]->(:Usuario)-[:SIGUE]->(sugerido:Usuario)
WHERE sugerido <> a AND NOT (a)-[:SIGUE]->(sugerido)
RETURN sugerido.nombre AS sugerencia, count(*) AS en_comun
ORDER BY en_comun DESC;
```

Resultado esperado: `c` y `d`, con `en_comun = 1` cada una (`a` solo sigue a `b`).
Es "los amigos de mis amigos". En SQL sería un autojoin de la tabla, y aquí es solo un patrón con dos saltos.

### 3. El camino más corto de seguidores desde 'a' hasta 'h':

```cypher
MATCH p = SHORTEST 1 (a:Usuario {nombre:'a'})-[:SIGUE]->+(b:Usuario {nombre:'h'})
RETURN [n IN nodes(p) | n.nombre] AS camino, length(p) AS saltos;
```

Resultado esperado: `a --> b --> c --> g --> h`.
`SHORTEST` cuenta saltos, no pesos. Pero también se podría para pesos usando la extenxión GDS (por ejemplo Dijkstra) con una propiedad numérica en la relación.

### 4. Crear una nueva relación:

```cypher
CREATE (g:Grupo {nombre:'Le gustan los videojuegos'});

MATCH (g:Grupo), (u:Usuario)
WHERE u.nombre IN ['a','b','e']
CREATE (u)-[:MIEMBRO_DE {desde: date('2026-12-05')}]->(g);

MATCH (a:Usuario {nombre:'a'})-[:MIEMBRO_DE]->(g:Grupo)<-[:MIEMBRO_DE]-(otro:Usuario)
WHERE NOT (a)-[:SIGUE]->(otro)
RETURN otro.nombre AS sugerencia, g.nombre AS grupo;
```

Resultado esperado: `e`, del grupo "Le gustan los videojuegos" (`b` queda fuera porque `a` ya lo sigue).
Con esta consulta se añade un tipo nuevo de nodo y de relación sin necesidad de hacer una migración, ni `ALTER TABLE` para modificar la tabla.

### 5. A quién le sigue más gente:

- Primero ejecuta:
```cypher
MATCH (source:Usuario)-[:SIGUE]->(target:Usuario)
RETURN gds.graph.project('redSocial', source, target);
```

- Segundo ejecuta:
```cypher
CALL gds.pageRank.stream('redSocial')
YIELD nodeId, score
RETURN gds.util.asNode(nodeId).nombre AS usuario, score
ORDER BY score DESC;
```

Resultado esperado: a `b`, porque le siguen cuatro usuarios (`a`, `c`, `d` y `e`).
Para esta consulta se usa la extensión de GDS. El algoritmo se ejecuta en tres pasos: proyectar el grafo en memoria, ejecutar PageRank y leer los resultados.

## Parar y reiniciar

```bash
docker compose down       # conserva los datos
docker compose down -v    # borra los datos (empezar de cero)
```

## Autores

Fátima Martín García-Gasco y María Pajares Vázquez.