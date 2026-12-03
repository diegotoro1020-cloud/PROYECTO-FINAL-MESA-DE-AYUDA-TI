// Servidor MCP - Mesa de ayuda de TI (Logística Pacífico S.A.S.)
// IMPORTANTE: el servidor habla por stdio, así que NUNCA usar console.log (rompe el protocolo).
// Para depurar usar console.error.

import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import { createClient } from "@supabase/supabase-js";
import { z } from "zod";
import dotenv from "dotenv";
import { fileURLToPath } from "node:url";

// Carga el .env de la carpeta del proyecto (Claude Desktop arranca el proceso desde otra ruta)
dotenv.config({ path: fileURLToPath(new URL("../.env", import.meta.url)), quiet: true });

const { SUPABASE_URL, SUPABASE_KEY } = process.env;
if (!SUPABASE_URL || !SUPABASE_KEY) {
  console.error("Faltan SUPABASE_URL o SUPABASE_KEY en el archivo .env");
  process.exit(1);
}
const db = createClient(SUPABASE_URL, SUPABASE_KEY);

// ---------- Reglas del negocio ----------
const HORAS_SLA = { alta: 4, media: 24, baja: 72 };
const ESTADOS = ["abierto", "en_progreso", "escalado", "resuelto", "cerrado"];
const PRIORIDADES = ["alta", "media", "baja"];
const CATEGORIAS = ["hardware", "software", "red", "accesos", "otro"];
const ESTADOS_ACTIVOS = ["abierto", "en_progreso", "escalado"];

const radicadoSchema = z
  .string()
  .regex(/^TI-\d{4}$/, "El radicado debe tener el formato TI-0001");

// Texto libre: largo limitado y sin caracteres de control
const textoLibre = (max) =>
  z.string().trim().min(3).max(max).transform((t) => t.replace(/[\u0000-\u001f]/g, " "));

function calcularTiempos(t, ahora = new Date()) {
  const inicio = new Date(t.fecha);
  const vence = new Date(inicio.getTime() + HORAS_SLA[t.prioridad] * 3600 * 1000);
  const fin = t.fecha_cierre ? new Date(t.fecha_cierre) : ahora;
  const activo = ESTADOS_ACTIVOS.includes(t.estado);
  const horasRestantes = (vence - ahora) / 3600000;
  return {
    vence: vence.toISOString(),
    horas_restantes: activo ? Number(horasRestantes.toFixed(1)) : null,
    dentro_de_tiempo: fin <= vence,
    // "Por vencer" = activo y le queda el 25 % o menos de su tiempo (o ya venció)
    por_vencer: activo && horasRestantes <= HORAS_SLA[t.prioridad] * 0.25,
  };
}

const ok = (data) => ({ content: [{ type: "text", text: JSON.stringify(data, null, 2) }] });
const fallo = (msg) => ({ content: [{ type: "text", text: `Error: ${msg}` }], isError: true });

// Asigna el técnico de la categoría con menos tickets activos
async function asignarTecnico(categoria) {
  const { data: tecnicos } = await db.from("tecnicos").select("id, nombre, especialidad");
  if (!tecnicos?.length) return null;
  const candidatos = tecnicos.filter((t) => t.especialidad === categoria);
  const lista = candidatos.length ? candidatos : tecnicos;
  const { data: activos } = await db
    .from("tickets")
    .select("tecnico_id")
    .in("estado", ESTADOS_ACTIVOS);
  const carga = (id) => (activos || []).filter((a) => a.tecnico_id === id).length;
  return lista.sort((a, b) => carga(a.id) - carga(b.id))[0];
}

// ---------- Servidor ----------
const server = new McpServer({ name: "mesa-ayuda-ti", version: "1.0.0" });

// 1. crear_ticket
server.registerTool(
  "crear_ticket",
  {
    title: "Crear ticket",
    description:
      "Registra una nueva solicitud de soporte de TI y devuelve su radicado (TI-0001). " +
      "Usar cuando un empleado reporta un problema. Asigna técnico automáticamente según la categoría y la carga.",
    inputSchema: {
      descripcion: textoLibre(500).describe("Descripción del problema en palabras del solicitante"),
      solicitante: textoLibre(80).describe("Nombre de quien reporta"),
      area: textoLibre(60).describe("Área de la empresa (Contabilidad, Bodega, Ventas...)"),
      categoria: z.enum(CATEGORIAS).optional().describe("Categoría si ya se conoce"),
      prioridad: z.enum(PRIORIDADES).optional().describe("Prioridad si ya se conoce"),
    },
  },
  async ({ descripcion, solicitante, area, categoria = "otro", prioridad = "media" }) => {
    // Regla de seguridad: cambio de contraseña siempre se escala a un técnico
    const esClave = /contrase(ñ|n)a|clave|password/i.test(descripcion);
    if (esClave) categoria = "accesos";
    const tecnico = await asignarTecnico(categoria);

    const { data, error } = await db
      .from("tickets")
      .insert({
        descripcion, solicitante, area, categoria, prioridad,
        estado: esClave ? "escalado" : "abierto",
        tecnico_id: tecnico?.id ?? null,
      })
      .select("radicado, estado, categoria, prioridad")
      .single();
    if (error) return fallo("no se pudo consultar");

    await db.from("historial_ticket").insert({
      radicado: data.radicado, estado_nuevo: data.estado,
      nota: esClave ? "Solicitud de contraseña: escalada a técnico" : "Ticket creado", autor: "mcp",
    });
    return ok({ ...data, tecnico: tecnico?.nombre ?? "sin asignar" });
  }
);

// 2. consultar_ticket
server.registerTool(
  "consultar_ticket",
  {
    title: "Consultar ticket",
    description: "Devuelve el estado, el técnico asignado, los tiempos y el historial de un ticket por su radicado.",
    inputSchema: { radicado: radicadoSchema.describe("Radicado, ej. TI-0004") },
  },
  async ({ radicado }) => {
    const { data: t, error } = await db
      .from("tickets")
      .select("*, tecnicos(nombre)")
      .eq("radicado", radicado)
      .maybeSingle();
    if (error) return fallo("no se pudo consultar");
    if (!t) return fallo(`no existe el ticket ${radicado}`);
    const { data: historial } = await db
      .from("historial_ticket")
      .select("fecha, estado_anterior, estado_nuevo, nota, autor")
      .eq("radicado", radicado)
      .order("fecha");
    const { tecnicos, ...ticket } = t;
    return ok({ ...ticket, tecnico: tecnicos?.nombre ?? "sin asignar", ...calcularTiempos(t), historial });
  }
);

// 3. listar_tickets
server.registerTool(
  "listar_tickets",
  {
    title: "Listar tickets",
    description:
      "Lista tickets filtrados por estado y/o prioridad. Con solo_por_vencer=true devuelve solo los tickets " +
      "activos a los que les queda el 25 % o menos de su tiempo (alta 4 h, media 24 h, baja 72 h). " +
      "Úsalo para preguntas como '¿qué tickets de alta prioridad están por vencer?'.",
    inputSchema: {
      estado: z.enum(ESTADOS).optional(),
      prioridad: z.enum(PRIORIDADES).optional(),
      solo_por_vencer: z.boolean().optional().default(false),
      limite: z.number().int().min(1).max(100).optional().default(30),
    },
  },
  async ({ estado, prioridad, solo_por_vencer, limite }) => {
    let q = db
      .from("tickets")
      .select("radicado, fecha, solicitante, area, descripcion, categoria, prioridad, estado, fecha_cierre")
      .order("fecha", { ascending: false })
      .limit(limite);
    if (estado) q = q.eq("estado", estado);
    else if (solo_por_vencer) q = q.in("estado", ESTADOS_ACTIVOS);
    if (prioridad) q = q.eq("prioridad", prioridad);
    const { data, error } = await q;
    if (error) return fallo("no se pudo listar");
    let lista = data.map((t) => ({ ...t, ...calcularTiempos(t) }));
    if (solo_por_vencer) lista = lista.filter((t) => t.por_vencer);
    return ok({ total: lista.length, tickets: lista });
  }
);

// 4. actualizar_estado
server.registerTool(
  "actualizar_estado",
  {
    title: "Actualizar estado",
    description:
      "Cambia el estado de un ticket y deja una nota en el historial. " +
      "Regla: un ticket de prioridad alta NO se puede cerrar desde aquí; debe cerrarlo un técnico.",
    inputSchema: {
      radicado: radicadoSchema,
      estado: z.enum(ESTADOS),
      nota: textoLibre(300).describe("Nota del técnico sobre el cambio"),
    },
  },
  async ({ radicado, estado, nota }) => {
    const { data: t } = await db
      .from("tickets")
      .select("estado, prioridad, fecha_primera_respuesta")
      .eq("radicado", radicado)
      .maybeSingle();
    if (!t) return fallo(`no existe el ticket ${radicado}`);
    if (t.estado === "cerrado") return fallo("el ticket ya está cerrado");
    if (estado === "cerrado" && t.prioridad === "alta")
      return fallo("un ticket de prioridad alta solo lo puede cerrar un técnico. Puedes marcarlo como 'resuelto'.");

    const cambios = { estado };
    if (!t.fecha_primera_respuesta && estado !== "abierto") cambios.fecha_primera_respuesta = new Date().toISOString();
    if (estado === "resuelto" || estado === "cerrado") cambios.fecha_cierre = new Date().toISOString();

    const { error } = await db.from("tickets").update(cambios).eq("radicado", radicado);
    if (error) return fallo("no se pudo actualizar");
    await db.from("historial_ticket").insert({
      radicado, estado_anterior: t.estado, estado_nuevo: estado, nota, autor: "mcp",
    });
    return ok({ radicado, estado_anterior: t.estado, estado_nuevo: estado, nota });
  }
);

// 5. buscar_solucion
server.registerTool(
  "buscar_solucion",
  {
    title: "Buscar solución",
    description:
      "Busca en la base de conocimiento soluciones parecidas al problema descrito y devuelve hasta 3 con sus pasos. " +
      "Nunca se usa para problemas de contraseñas: esos se escalan a un técnico.",
    inputSchema: { texto: textoLibre(300).describe("Problema en palabras del usuario") },
  },
  async ({ texto }) => {
    if (/contrase(ñ|n)a|clave|password/i.test(texto))
      return ok({ encontradas: 0, mensaje: "Las solicitudes de contraseña se escalan a un técnico. No se entregan claves." });

    const palabras = texto
      .toLowerCase()
      .normalize("NFD").replace(/[̀-ͯ]/g, "")
      .split(/[^a-z0-9]+/)
      .filter((p) => p.length >= 4);

    const { data, error } = await db.from("base_conocimiento").select("id, titulo, categoria, palabras_clave, pasos");
    if (error) return fallo("no se pudo consultar la base de conocimiento");

    const quitarTildes = (s) => s.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
    const resultados = data
      .map((s) => {
        const claves = quitarTildes(s.palabras_clave + " " + s.titulo);
        const puntaje = palabras.filter((p) => claves.includes(p)).length;
        return { ...s, puntaje };
      })
      .filter((s) => s.puntaje > 0)
      .sort((a, b) => b.puntaje - a.puntaje)
      .slice(0, 3)
      .map(({ palabras_clave, ...s }) => s);

    return ok({ encontradas: resultados.length, soluciones: resultados });
  }
);

// 6. resumen_tiempos
server.registerTool(
  "resumen_tiempos",
  {
    title: "Resumen de tiempos",
    description: "Cuenta, por prioridad, cuántos tickets están dentro y fuera del tiempo de atención (alta 4 h, media 24 h, baja 72 h).",
    inputSchema: {},
  },
  async () => {
    const { data, error } = await db.from("tickets").select("fecha, prioridad, estado, fecha_cierre");
    if (error) return fallo("no se pudo calcular el resumen");
    const resumen = {};
    for (const p of PRIORIDADES) resumen[p] = { horas_sla: HORAS_SLA[p], dentro: 0, fuera: 0, por_vencer: 0 };
    for (const t of data) {
      const c = calcularTiempos(t);
      resumen[t.prioridad][c.dentro_de_tiempo ? "dentro" : "fuera"]++;
      if (c.por_vencer) resumen[t.prioridad].por_vencer++;
    }
    for (const p of PRIORIDADES) {
      const r = resumen[p];
      const total = r.dentro + r.fuera;
      r.porcentaje_a_tiempo = total ? Math.round((r.dentro / total) * 100) : null;
    }
    return ok(resumen);
  }
);

// ---------- Arranque ----------
const transport = new StdioServerTransport();
await server.connect(transport);
console.error("Servidor MCP mesa-ayuda-ti listo");
