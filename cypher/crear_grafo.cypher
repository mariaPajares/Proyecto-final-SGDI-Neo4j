MATCH (n) DETACH DELETE n;

UNWIND [
  {nombre:'a'}, {nombre:'b'}, {nombre:'c'}, {nombre:'d'}, {nombre:'e'}, {nombre:'f'},
  {nombre:'g'}, {nombre:'h'}
] AS u
CREATE (x:Usuario) SET x = u;

UNWIND ['Videojuegos','Libros','Deportes'] AS t
CREATE (:Tema {nombre: t});

UNWIND [
  {autor:'a', contenido:'Hola, este es mi primer post!', fecha:'2026-12-01', tema:'Videojuegos'},
  {autor:'b', contenido:'Mi videojuego favorito es Zelda', fecha:'2026-12-02', tema:'Videojuegos'},
  {autor:'c', contenido:'Reseña de libro', fecha:'2026-12-03', tema:'Libros'},
  {autor:'d', contenido:'Resumen del partido', fecha:'2026-12-04', tema:'Deportes'}
] AS p
MATCH (u:Usuario {nombre: p.autor}), (t:Tema {nombre: p.tema})
CREATE (u)-[:PUBLICA]->(:Publicacion {contenido: p.contenido, fecha: date(p.fecha)})-[:TRATA_DE]->(t);

UNWIND [
  ['a','b','2026-01-10'], ['b','c','2026-02-05'], ['c','a','2026-02-20'],
  ['c','b','2026-03-01'], ['d','b','2026-03-15'], ['e','b','2026-04-02'],
  ['b','d','2026-04-20'], ['d','e','2026-05-11'], ['c','g','2026-06-01'],
  ['g','h','2026-06-18'], ['h','f','2026-07-04'], ['e','f','2026-07-30']
] AS s
MATCH (a:Usuario {nombre: s[0]}), (b:Usuario {nombre: s[1]})
CREATE (a)-[:SIGUE {desde: date(s[2])}]->(b);