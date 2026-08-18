import * as admin from "firebase-admin";
import * as functions from "firebase-functions";

admin.initializeApp();
const db = admin.firestore();

// ─────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────

function randomCode(len = 6): string {
  const chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  let code = "";
  for (let i = 0; i < len; i++) {
    code += chars[Math.floor(Math.random() * chars.length)];
  }
  return code;
}

function randomFrom<T>(arr: T[]): T {
  return arr[Math.floor(Math.random() * arr.length)];
}

// Tabla de roles por número de jugadores (reglamento 1.4)
function buildRoleList(count: number): string[] {
  const table: Record<number, { lobos: number; especiales: string[] }> = {
    5:  { lobos: 1, especiales: ["vidente"] },
    6:  { lobos: 1, especiales: ["vidente", "bruja"] },
    7:  { lobos: 2, especiales: ["vidente", "bruja"] },
    8:  { lobos: 2, especiales: ["vidente", "bruja", "cazador"] },
    9:  { lobos: 2, especiales: ["vidente", "bruja", "cazador", "cupido"] },
    10: { lobos: 3, especiales: ["vidente", "bruja", "cazador", "cupido"] },
    12: { lobos: 3, especiales: ["vidente", "bruja", "cazador", "cupido"] },
    15: { lobos: 4, especiales: ["vidente", "bruja", "cazador", "cupido"] },
    18: { lobos: 5, especiales: ["vidente", "bruja", "cazador", "cupido"] },
  };

  // Encontrar la entrada más cercana por debajo o igual
  const keys = Object.keys(table).map(Number).sort((a, b) => a - b);
  let cfg = table[5];
  for (const k of keys) {
    if (count >= k) cfg = table[k];
  }

  // Escalar lobos linealmente para conteos mayores a 18
  let lobos = cfg.lobos;
  if (count > 18) lobos = Math.floor(count / 3.6);

  const roles: string[] = [];
  for (let i = 0; i < lobos; i++) roles.push("hombresLobo");
  for (const r of cfg.especiales) roles.push(r);
  while (roles.length < count) roles.push("aldeano");
  return roles;
}

// Mezclar array (Fisher-Yates)
function shuffle<T>(arr: T[]): T[] {
  const a = [...arr];
  for (let i = a.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [a[i], a[j]] = [a[j], a[i]];
  }
  return a;
}

// Verificar condición de victoria → devuelve 'aldeanos' | 'lobos' | 'enamorados' | null
async function checkVictory(roomId: string): Promise<string | null> {
  const playersSnap = await db
    .collection("rooms")
    .doc(roomId)
    .collection("players")
    .get();

  const players = playersSnap.docs.map((d) => ({ id: d.id, ...d.data() })) as any[];
  const vivos = players.filter((p) => p.vivo);

  const lobosVivos = vivos.filter((p) => p.rol === "hombresLobo");
  const noLobosVivos = vivos.filter((p) => p.rol !== "hombresLobo");

  // Comprobar enamorados (ambos vivos y siendo los dos últimos)
  const enamoradosVivos = vivos.filter((p) => p.enamoradoDe);
  if (
    enamoradosVivos.length === 2 &&
    vivos.length === 2 &&
    enamoradosVivos[0].enamoradoDe === enamoradosVivos[1].id &&
    enamoradosVivos[1].enamoradoDe === enamoradosVivos[0].id
  ) {
    const distintosBandos =
      (enamoradosVivos[0].rol === "hombresLobo") !==
      (enamoradosVivos[1].rol === "hombresLobo");
    if (distintosBandos) return "enamorados";
  }

  if (lobosVivos.length === 0) return "aldeanos";
  if (lobosVivos.length >= noLobosVivos.length) return "lobos";
  return null;
}

async function finalizarPartida(roomId: string, ganador: string): Promise<void> {
  await db.collection("rooms").doc(roomId).update({
    estado: "finalizado",
    ganador,
  });
}

// Determinar cuál es la próxima fase de noche (saltando fases sin jugadores vivos con ese rol)
async function nextNightPhase(
  roomId: string,
  currentFase: string | null,
  ronda: number
): Promise<string | null> {
  const playersSnap = await db
    .collection("rooms")
    .doc(roomId)
    .collection("players")
    .get();
  const players = playersSnap.docs.map((d) => ({ id: d.id, ...d.data() })) as any[];
  const vivos = players.filter((p) => p.vivo);

  const hasRole = (rol: string) => vivos.some((p) => p.rol === rol);

  const fases: Array<{ fase: string; condition: () => boolean }> = [
    { fase: "cupidoActua", condition: () => ronda === 1 && hasRole("cupido") },
    { fase: "videnteActua", condition: () => hasRole("vidente") },
    { fase: "lobosActuan",  condition: () => hasRole("hombresLobo") },
    { fase: "brujaActua",   condition: () => hasRole("bruja") },
    { fase: "cazadorActua", condition: () => false }, // solo si el cazador murió esta noche
    { fase: "resolucion",   condition: () => true },
  ];

  const order = fases.map((f) => f.fase);
  const currentIndex = currentFase ? order.indexOf(currentFase) : -1;

  for (let i = currentIndex + 1; i < fases.length; i++) {
    if (fases[i].condition()) return fases[i].fase;
  }
  return null;
}

// ─────────────────────────────────────────────
// Cloud Functions
// ─────────────────────────────────────────────

export const crearSala = functions.https.onCall(async (data) => {
  const { nombre, anfitrionId } = data;
  if (!nombre || !anfitrionId) throw new functions.https.HttpsError("invalid-argument", "Faltan datos");

  let codigo = randomCode();
  // Asegurar unicidad del código
  while (true) {
    const snap = await db.collection("rooms").where("codigo", "==", codigo).where("estado", "==", "lobby").get();
    if (snap.empty) break;
    codigo = randomCode();
  }

  const roomRef = db.collection("rooms").doc();
  await roomRef.set({
    codigo,
    estado: "lobby",
    rondaActual: 0,
    faseNoche: null,
    anfitrionId,
    ganador: null,
    jugadoresIds: [anfitrionId],
    config: {
      tiempoDiscusion: 180,
      tiempoVotacion: 60,
      tiempoAccionNocturna: 60,
      tiempoReconexion: 60,
      rondasDesconexionMax: 2,
    },
    creadoEn: admin.firestore.FieldValue.serverTimestamp(),
  });

  await roomRef.collection("players").doc(anfitrionId).set({
    nombre,
    rol: null,
    vivo: true,
    enamoradoDe: null,
    esAlguacil: false,
    desconectado: false,
    rondasDesconectado: 0,
    ultimaVez: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { roomId: roomRef.id, codigo };
});

export const unirseASala = functions.https.onCall(async (data) => {
  const { codigo, playerId, nombre } = data;
  if (!codigo || !playerId || !nombre) {
    throw new functions.https.HttpsError("invalid-argument", "Faltan datos");
  }

  const snap = await db
    .collection("rooms")
    .where("codigo", "==", codigo.toUpperCase())
    .where("estado", "==", "lobby")
    .limit(1)
    .get();

  if (snap.empty) {
    throw new functions.https.HttpsError("not-found", "Sala no encontrada o ya iniciada");
  }

  const roomDoc = snap.docs[0];
  const roomId = roomDoc.id;
  const roomData = roomDoc.data();

  if ((roomData.jugadoresIds || []).length >= 30) {
    throw new functions.https.HttpsError("resource-exhausted", "Sala llena (máximo 30 jugadores)");
  }

  await roomDoc.ref.update({
    jugadoresIds: admin.firestore.FieldValue.arrayUnion(playerId),
  });

  await roomDoc.ref.collection("players").doc(playerId).set({
    nombre,
    rol: null,
    vivo: true,
    enamoradoDe: null,
    esAlguacil: false,
    desconectado: false,
    rondasDesconectado: 0,
    ultimaVez: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { roomId };
});

export const iniciarPartida = functions.https.onCall(async (data) => {
  const { roomId } = data;
  if (!roomId) throw new functions.https.HttpsError("invalid-argument", "Falta roomId");

  const roomRef = db.collection("rooms").doc(roomId);
  const roomSnap = await roomRef.get();
  if (!roomSnap.exists) throw new functions.https.HttpsError("not-found", "Sala no encontrada");

  const roomData = roomSnap.data()!;
  if (roomData.estado !== "lobby") {
    throw new functions.https.HttpsError("failed-precondition", "La partida ya inició");
  }

  const playersSnap = await roomRef.collection("players").get();
  const players = playersSnap.docs;

  if (players.length < 5) {
    throw new functions.https.HttpsError("failed-precondition", "Mínimo 5 jugadores para iniciar");
  }

  // Repartir roles
  const roles = shuffle(buildRoleList(players.length));
  const batch = db.batch();

  players.forEach((doc, i) => {
    batch.update(doc.ref, { rol: roles[i] });
  });

  // Iniciar primera noche
  batch.update(roomRef, {
    estado: "noche",
    rondaActual: 1,
    faseNoche: "cupidoActua",
  });

  await batch.commit();

  // Si no hay Cupido, avanzar inmediatamente
  const hasCupido = roles.includes("cupido");
  if (!hasCupido) {
    await avanzarFaseInterna(roomId, "cupidoActua", 1);
  }
});

// Avanzar fase nocturna (llamado por el cliente cuando un jugador confirma su acción
// o cuando expira el temporizador)
export const avanzarFase = functions.https.onCall(async (data) => {
  const { roomId } = data;
  if (!roomId) throw new functions.https.HttpsError("invalid-argument", "Falta roomId");

  const roomSnap = await db.collection("rooms").doc(roomId).get();
  if (!roomSnap.exists) throw new functions.https.HttpsError("not-found", "Sala no encontrada");
  const roomData = roomSnap.data()!;

  await avanzarFaseInterna(roomId, roomData.faseNoche, roomData.rondaActual);
});

async function avanzarFaseInterna(
  roomId: string,
  currentFase: string | null,
  ronda: number
): Promise<void> {
  const roomRef = db.collection("rooms").doc(roomId);

  if (currentFase === "lobosActuan") {
    // Calcular víctima de los lobos por mayoría
    await resolverVotoLobos(roomId, ronda);
  }

  if (currentFase === "videnteActua") {
    // Calcular resultado de la investigación de la vidente
    await resolverVidente(roomId, ronda);
  }

  if (currentFase === "resolucion") {
    await resolverNocheInterna(roomId, ronda);
    return;
  }

  const next = await nextNightPhase(roomId, currentFase, ronda);
  if (next) {
    await roomRef.update({ faseNoche: next });
  } else {
    // Resolver noche
    await resolverNocheInterna(roomId, ronda);
  }
}

async function resolverVotoLobos(roomId: string, ronda: number): Promise<void> {
  const votosSnap = await db
    .collection("rooms")
    .doc(roomId)
    .collection("loboVotos")
    .doc(`${ronda}`)
    .collection("votos")
    .get();

  const conteo: Record<string, number> = {};
  for (const d of votosSnap.docs) {
    const obj = d.data().objetivo as string;
    conteo[obj] = (conteo[obj] || 0) + 1;
  }

  const max = Math.max(...Object.values(conteo), 0);
  const empatados = Object.keys(conteo).filter((id) => conteo[id] === max);
  const victima = empatados.length === 1 ? empatados[0] : randomFrom(empatados);

  await db
    .collection("rooms")
    .doc(roomId)
    .collection("nightActions")
    .doc(`${ronda}`)
    .set({ loboVictima: victima }, { merge: true });
}

async function resolverVidente(roomId: string, ronda: number): Promise<void> {
  const naSnap = await db
    .collection("rooms")
    .doc(roomId)
    .collection("nightActions")
    .doc(`${ronda}`)
    .get();

  const objetivo = naSnap.data()?.videnteObjetivo as string | undefined;
  if (!objetivo) return;

  const playerSnap = await db
    .collection("rooms")
    .doc(roomId)
    .collection("players")
    .doc(objetivo)
    .get();

  const esLobo = playerSnap.data()?.rol === "hombresLobo";
  await db
    .collection("rooms")
    .doc(roomId)
    .collection("nightActions")
    .doc(`${ronda}`)
    .set({ videnteResultado: esLobo }, { merge: true });
}

export const resolverNoche = functions.https.onCall(async (data) => {
  const { roomId } = data;
  if (!roomId) throw new functions.https.HttpsError("invalid-argument", "Falta roomId");
  const roomSnap = await db.collection("rooms").doc(roomId).get();
  const ronda = roomSnap.data()?.rondaActual ?? 1;
  await resolverNocheInterna(roomId, ronda);
});

async function resolverNocheInterna(roomId: string, ronda: number): Promise<void> {
  const roomRef = db.collection("rooms").doc(roomId);
  const naSnap = await roomRef.collection("nightActions").doc(`${ronda}`).get();
  const na = naSnap.data() || {};

  const playersSnap = await roomRef.collection("players").get();
  const players = playersSnap.docs.map((d) => ({ id: d.id, ...d.data() })) as any[];

  const muertosSet = new Set<string>();

  // Víctima de los lobos
  if (na.loboVictima) muertosSet.add(na.loboVictima);

  // Bruja salva
  if (na.brujaVida && muertosSet.has(na.brujaVida)) {
    muertosSet.delete(na.brujaVida);
  }

  // Bruja mata
  if (na.brujaMuerte) muertosSet.add(na.brujaMuerte);

  // Cupido: si muere uno de los enamorados, el otro muere también
  const procesarEnamorados = (muertos: Set<string>) => {
    const vivosActuales = players.filter((p) => !muertos.has(p.id));
    for (const p of vivosActuales) {
      if (p.enamoradoDe && muertos.has(p.enamoradoDe)) {
        muertos.add(p.id);
      }
    }
  };
  procesarEnamorados(muertosSet);

  // Cazador: si murió el cazador, esperar su disparo
  const cazador = players.find((p) => p.rol === "cazador" && muertosSet.has(p.id));
  if (cazador) {
    // El cazador dispara (su elección ya debe estar en nightActions o se pasa)
    if (na.cazadorDisparo && !muertosSet.has(na.cazadorDisparo)) {
      muertosSet.add(na.cazadorDisparo);
    }
    // Enamorados del disparo del cazador
    procesarEnamorados(muertosSet);
  }

  const muertos = Array.from(muertosSet);
  const batch = db.batch();

  // Marcar como muertos
  for (const id of muertos) {
    batch.update(roomRef.collection("players").doc(id), { vivo: false });
  }

  // Guardar lista de muertos
  batch.set(
    roomRef.collection("nightActions").doc(`${ronda}`),
    { muertosNoche: muertos },
    { merge: true }
  );

  // Evento de amanecer
  const eventoRef = roomRef.collection("eventos").doc();
  const nombresMuertos = players
    .filter((p) => muertos.includes(p.id))
    .map((p) => p.nombre);

  batch.set(eventoRef, {
    tipo: "amanecer",
    descripcion:
      muertos.length === 0
        ? "Nadie murió esta noche."
        : `Murieron esta noche: ${nombresMuertos.join(", ")}.`,
    muertos: nombresMuertos,
    ronda,
    timestamp: admin.firestore.FieldValue.serverTimestamp(),
  });

  // Pasar a fase de día
  batch.update(roomRef, { estado: "dia", faseNoche: null });

  await batch.commit();

  // Verificar victoria
  const ganador = await checkVictory(roomId);
  if (ganador) {
    await finalizarPartida(roomId, ganador);
  }
}

export const resolverLinchamiento = functions.https.onCall(async (data) => {
  const { roomId, ronda } = data;
  if (!roomId || ronda == null) throw new functions.https.HttpsError("invalid-argument", "Faltan datos");

  const roomRef = db.collection("rooms").doc(roomId);
  const votosSnap = await roomRef
    .collection("votes")
    .doc(`${ronda}`)
    .collection("votos")
    .get();

  const playersSnap = await roomRef.collection("players").get();
  const players = playersSnap.docs.map((d) => ({ id: d.id, ...d.data() })) as any[];
  const vivos = players.filter((p) => p.vivo);

  // Contar votos (el alguacil cuenta doble)
  const conteo: Record<string, number> = {};
  for (const d of votosSnap.docs) {
    const votanteId = d.id;
    const objetivoId = d.data().objetivo as string;
    const votante = players.find((p) => p.id === votanteId);
    const peso = votante?.esAlguacil ? 2 : 1;
    conteo[objetivoId] = (conteo[objetivoId] || 0) + peso;
  }

  if (Object.keys(conteo).length === 0) {
    // Sin votos: avanzar a siguiente noche sin linchamiento
    await iniciarSiguienteRonda(roomId, ronda, null);
    return;
  }

  const max = Math.max(...Object.values(conteo));
  const empatados = Object.keys(conteo).filter((id) => conteo[id] === max);

  if (empatados.length === 1) {
    // Hay ganador claro → linchar
    await ejecutarLinchamiento(roomId, ronda, empatados[0], players, vivos);
  } else {
    // Empate → segunda vuelta entre empatados
    await roomRef.update({ estado: "votacion", faseNoche: null });
    await roomRef
      .collection("nightActions")
      .doc(`${ronda}`)
      .set({ empatadosLinchamiento: empatados }, { merge: true });
  }
});

export const resolverSegundaVuelta = functions.https.onCall(async (data) => {
  const { roomId, ronda } = data;
  if (!roomId || ronda == null) throw new functions.https.HttpsError("invalid-argument", "Faltan datos");

  const roomRef = db.collection("rooms").doc(roomId);
  const votosSnap = await roomRef
    .collection("votes")
    .doc(`${ronda}_segunda`)
    .collection("votos")
    .get();

  const playersSnap = await roomRef.collection("players").get();
  const players = playersSnap.docs.map((d) => ({ id: d.id, ...d.data() })) as any[];
  const vivos = players.filter((p) => p.vivo);

  const conteo: Record<string, number> = {};
  for (const d of votosSnap.docs) {
    const votanteId = d.id;
    const objetivoId = d.data().objetivo as string;
    const votante = players.find((p) => p.id === votanteId);
    const peso = votante?.esAlguacil ? 2 : 1;
    conteo[objetivoId] = (conteo[objetivoId] || 0) + peso;
  }

  if (Object.keys(conteo).length === 0) {
    await iniciarSiguienteRonda(roomId, ronda, null);
    return;
  }

  const max = Math.max(...Object.values(conteo));
  const empatados = Object.keys(conteo).filter((id) => conteo[id] === max);

  if (empatados.length === 1) {
    await ejecutarLinchamiento(roomId, ronda, empatados[0], players, vivos);
  } else {
    // Doble empate → sin linchamiento ese día
    const eventoRef = roomRef.collection("eventos").doc();
    await eventoRef.set({
      tipo: "linchamiento",
      descripcion: "Empate persistente. Nadie fue linchado hoy.",
      muertos: [],
      ronda,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });
    await iniciarSiguienteRonda(roomId, ronda, null);
  }
});

async function ejecutarLinchamiento(
  roomId: string,
  ronda: number,
  linchadoId: string,
  players: any[],
  vivos: any[]
): Promise<void> {
  const roomRef = db.collection("rooms").doc(roomId);
  const linchado = players.find((p) => p.id === linchadoId);

  const muertosSet = new Set<string>([linchadoId]);

  // Enamorados
  for (const p of vivos) {
    if (p.enamoradoDe && muertosSet.has(p.enamoradoDe)) {
      muertosSet.add(p.id);
    }
  }

  // Si el linchado es el cazador, dispara (esperamos cazadorDisparo en nightActions)
  const naSnap = await roomRef.collection("nightActions").doc(`${ronda}`).get();
  const na = naSnap.data() || {};
  if (linchado?.rol === "cazador" && na.cazadorDisparo) {
    muertosSet.add(na.cazadorDisparo);
    // Enamorados del disparo
    for (const p of vivos) {
      if (p.enamoradoDe && muertosSet.has(p.enamoradoDe)) {
        muertosSet.add(p.id);
      }
    }
  }

  const muertos = Array.from(muertosSet);
  const batch = db.batch();

  for (const id of muertos) {
    batch.update(roomRef.collection("players").doc(id), { vivo: false });
  }

  const nombresMuertos = players
    .filter((p) => muertos.includes(p.id))
    .map((p) => p.nombre);

  const eventoRef = roomRef.collection("eventos").doc();
  batch.set(eventoRef, {
    tipo: "linchamiento",
    descripcion: `La aldea linchó a ${linchado?.nombre ?? linchadoId}. Era ${linchado?.rol ?? "?"}. ${muertos.length > 1 ? `También murieron: ${nombresMuertos.slice(1).join(", ")}.` : ""}`,
    muertos: nombresMuertos,
    ronda,
    timestamp: admin.firestore.FieldValue.serverTimestamp(),
  });

  await batch.commit();

  // Verificar victoria
  const ganador = await checkVictory(roomId);
  if (ganador) {
    await finalizarPartida(roomId, ganador);
    return;
  }

  await iniciarSiguienteRonda(roomId, ronda, linchadoId);
}

async function iniciarSiguienteRonda(
  roomId: string,
  rondaActual: number,
  _linchadoId: string | null
): Promise<void> {
  const roomRef = db.collection("rooms").doc(roomId);
  const nuevaRonda = rondaActual + 1;
  const primerFase = await nextNightPhase(roomId, null, nuevaRonda);

  await roomRef.update({
    estado: "noche",
    rondaActual: nuevaRonda,
    faseNoche: primerFase ?? "lobosActuan",
  });
}

export const votarAlguacil = functions.https.onCall(async (data) => {
  const { roomId, votanteId, candidatoId } = data;
  await db
    .collection("rooms")
    .doc(roomId)
    .collection("votosAlguacil")
    .doc(votanteId)
    .set({ candidato: candidatoId, ts: admin.firestore.FieldValue.serverTimestamp() });
});

export const nominarSucesorAlguacil = functions.https.onCall(async (data) => {
  const { roomId, sucesorId } = data;

  const playersSnap = await db
    .collection("rooms")
    .doc(roomId)
    .collection("players")
    .get();

  const batch = db.batch();
  for (const d of playersSnap.docs) {
    batch.update(d.ref, { esAlguacil: d.id === sucesorId });
  }
  await batch.commit();
});
