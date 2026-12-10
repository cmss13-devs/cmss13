/*
	ck3_remote.dm - lado SS13 do Tradutor de Almas.

	Este include e o ADAPTADOR do servidor: expoe o estado (Mind/Needs) e aceita verbos
	pelo ``world/Topic``, sem injecao e sem escrever memoria. Nada aqui depende do CK3,
	nem o CK3 depende daqui: os dois falam o mesmo contrato de parametros de URL.

	Ligar (duas linhas no seu codigo-base):

	1) adicione este arquivo ao ``.dme``;
	2) no TOPO de ``/world/Topic(T, addr, master, keys)``, antes de qualquer ``switch``:

		var/ck3 = ck3_remote_topic(T, addr, master, keys)
		if(!isnull(ck3))
			return ck3

		// ... o resto do seu Topic continua igual ...

	3) escolha quem a IA encarna. Duas formas:

		ck3_remote().actor = some_mob          // um mob so (compatibilidade)
		ck3_spawn("/mob/living/carbon/human")   // cria um individuo e o registra

	Cada individuo do roster tem um ``tag`` (``npc1``, ``npc2``... ou o que voce passar).
	Toda requisicao pode dizer quem age com ``actor=<tag>``; sem esse parametro vale o
	``actor`` legado. Sem nenhum dos dois o include responde a sonda, mas recusa agir:
	assim ele nunca "escolhe sozinho" um jogador.

	4) para a IA LER o que e dito no mundo (a transcricao que vira prompt), chame uma
	linha de dentro do proc de fala do SEU codebase (``say``/``Hear``/canal):

		ck3_note_chat(M.name, texto, "say", M)

	O ultimo argumento e o mob que falou (opcional): se ele for um individuo do roster,
	a fala ja sai marcada com o ``tag`` e com ``self=1``. Este include NAO redefine
	``say``/``Hear`` de ninguem: sem o gancho, ``op=chat`` simplesmente vem vazio.

	Contrato publicado em ``op=capabilities``:

		ok=1&schema=ck3.remote.caps/v1&game=...&version=...&verbs=...&status=...&mind=...

	Contrato de acao em ``op=act``:

		verb=<verbo>&intensity=1..5&target=<id ou ref>&p.<chave>=<valor>

	Contrato de leitura de prompt em ``op=chat`` (cursor ``since``):

		ok=1&schema=ck3.remote.chat/v1&count=N&next=<maior seq>&total=<no buffer>
		l1.seq=..&l1.time=..&l1.channel=say&l1.speaker=Gunther&l1.tag=npc1&l1.self=0&l1.message=..

	``since`` pula o que ja foi lido (o Python guarda ``next``), ``limit`` corta pela cauda
	(padrao 20, teto = o tamanho do buffer). ``self=1`` = foi um dos nossos individuos que
	falou, entao o cerebro nao deve responder a si mesmo.

	As rotinas ``do_*`` sao o ponto de adaptacao: procure "ADAPTE" abaixo. Onde o proc do
	seu codebase tem outro nome (cura, nutricao), a chamada usa ``hascall``/``vars[]`` para
	nao quebrar na compilacao de um fork diferente.
*/

#define CK3_REMOTE_SCHEMA "ck3.remote.caps/v1"
#define CK3_REMOTE_VERSION "1.0"

var/datum/ck3_remote/ck3_remote_singleton

/proc/ck3_remote()
	if(!ck3_remote_singleton)
		ck3_remote_singleton = new /datum/ck3_remote
	return ck3_remote_singleton

/proc/ck3_remote_reply(ok, msg)
	return list2params(list("ok" = ok ? "1" : "0", "message" = "[msg]"))

/datum/ck3_remote
	// quem a IA encarna no modo de um mob so. Deixe nulo ate o servidor escolher
	// (nunca escolha um jogador sozinho). Com roster, cada requisicao diz o seu ``actor``.
	var/mob/actor
	// roster de individuos: tag -> mob, e o mapa inverso mob -> tag
	var/list/agents = list()
	var/list/tags = list()
	var/list/agent_order = list()
	var/agent_seq = 0
	// verbos publicados na sonda; o executor so aceita o que esta aqui
	var/list/supported_verbs = list("heal", "feed", "rest", "follow", "say")
	// campos de estado expostos na sonda
	var/list/status_fields = list("actor", "name", "stat", "health", "nutrition", "hydration", "mood", "mind", "x", "y", "z", "chat")
	// ticks minimos entre duas acoes do MESMO ator (0 = sem espera)
	var/act_cooldown = 0
	var/list/next_act_by = list()
	// ultima fala de cada ator (status["chat"]); vazio ate o primeiro say
	var/list/said = list()
	// leitura de prompt: buffer circular das falas ouvidas no mundo (``op=chat``).
	// NAO e memoria de jogo: e a transcricao recente que o Python le como entrada.
	var/list/chat_log = list()
	var/chat_seq = 0
	var/chat_cap = 200

// ------------------------------------------------------------------ topico
/proc/ck3_remote_topic(T, addr, master, keys)
	var/list/p = ck3_remote_params(T, keys)
	if(p["ck3"] != "1")
		return null
	var/datum/ck3_remote/r = ck3_remote()
	switch(p["op"])
		if("capabilities")
			return r.caps_reply()
		if("status")
			return r.status_reply(p)
		if("act")
			return r.act_reply(p)
		if("roster")
			return r.roster_reply()
		if("spawn")
			return r.spawn_reply(p)
		if("chat")
			return r.chat_reply(p)
	return "ok=0&error=unknown+op"

/proc/ck3_remote_params(T, keys)
	var/list/p = list()
	if(islist(keys))
		// copia explicita: ``keys.Copy()`` nao resolve num argumento sem tipo no DM
		for(var/k in keys)
			p[k] = keys[k]
	else if(istext(keys))
		p = params2list(keys)
	var/q = findtext(T, "?")
	if(q)
		var/list/extra = params2list(copytext(T, q + 1))
		if(islist(extra))
			for(var/k in extra)
				if(!(k in p))
					p[k] = extra[k]
	return p

// ------------------------------------------------------------------ respostas
/datum/ck3_remote/proc/caps_reply()
	return list2params(list(
		"ok" = "1",
		"schema" = CK3_REMOTE_SCHEMA,
		"game" = "Space Station 13",
		"version" = CK3_REMOTE_VERSION,
		"verbs" = jointext(supported_verbs, ","),
		"status" = jointext(status_fields, ","),
		"mind" = "mood,mind",
		"chat" = "ck3.remote.chat/v1",
		"roster" = jointext(agent_order, ","),
		"agents" = "[agent_order.len]"))

// ------------------------------------------------------------------ vars tolerantes
// ``A.vars["x"]`` NAO e seguro: em BYOND isso vale o mesmo que ``A.x`` e levanta
// runtime error quando a var nao existe no tipo. Estas duas procs conferem
// pertencimento antes de ler/escrever, para que um fork com nomes diferentes
// (ou um mob minimo de teste) nao derrube o loop.
/datum/ck3_remote/proc/var_of(atom/A, key, default)
	if(!A || !key)
		return default
	var/list/V = A.vars
	if(V && (key in V))
		return V[key]
	return default

/datum/ck3_remote/proc/set_var(atom/A, key, value)
	if(!A || !key)
		return 0
	var/list/V = A.vars
	if(!V || !(key in V))
		return 0
	V[key] = value
	return 1

// ------------------------------------------------------------------ quem age
// ``actor=<tag>`` na requisicao escolhe o individuo; sem ele vale o ``actor`` legado.
/datum/ck3_remote/proc/requested_actor(list/p)
	if(!islist(p))
		return ""
	var/tag = p["actor"]
	if(!tag)
		return ""
	return lowertext("[tag]")

/datum/ck3_remote/proc/actor_from(list/p)
	var/tag = requested_actor(p)
	if(!tag)
		return actor
	return agents[tag]

// ------------------------------------------------------------------ roster
/datum/ck3_remote/proc/register_mob(mob/M, tag)
	if(!ismob(M))
		return null
	if(!tag || !length("[tag]"))
		agent_seq += 1
		tag = "npc[agent_seq]"
	tag = lowertext("[tag]")
	agents[tag] = M
	tags[M] = tag
	if(!(tag in agent_order))
		agent_order += tag
	return tag

/datum/ck3_remote/proc/roster_reply()
	var/list/out = list("ok" = "1", "schema" = "ck3.remote.roster/v1")
	var/i = 0
	var/st = 0
	for(var/tag in agent_order)
		var/mob/M = agents[tag]
		if(!M)
			continue
		i += 1
		st = var_of(M, "stat", 0)    // stat nao existe no /mob base do BYOND
		out["a[i].actor"] = tag
		out["a[i].name"] = "[M.name]"
		out["a[i].ref"] = "\ref[M]"
		out["a[i].stat"] = isnull(st) ? "0" : "[st]"
	out["count"] = "[i]"
	return list2params(out)

// ------------------------------------------------------------------ leitura de prompt
// Chamado pelo proc de fala do codebase (``say``/``Hear``/canal). Nao decide nada: so
// guarda a transcricao recente. ``from`` e opcional, mas e o que permite marcar a fala com
// o ``tag`` do individuo e com ``self=1`` (para o cerebro nao responder a si mesmo).
/datum/ck3_remote/proc/note_chat(speaker, message, channel, atom/movable/from)
	if(isnull(message) || !length("[message]"))
		return null
	var/msg = "[message]"
	var/who = speaker ? "[speaker]" : (from ? "[from.name]" : "?")
	var/tag = from && ismob(from) ? tags[from] : null
	// self = fala de um dos nossos: tag do roster OU o ``actor`` legado (um mob so).
	var/mine = (tag || (from && from == actor)) ? "1" : "0"
	// o mesmo say pode chegar duas vezes (o nosso do_say + o gancho do fork no say);
	// repeticao no MESMO tick e a mesma fala, nao duas.
	if(chat_log.len)
		var/list/last = chat_log[chat_log.len]
		if(last["message"] == msg && last["speaker"] == who && (world.time - last["time"]) <= 3)
			return last
	chat_seq += 1
	var/list/entry = list(
		"seq" = chat_seq,
		"time" = world.time,
		"channel" = channel ? lowertext("[channel]") : "say",
		"speaker" = who,
		"tag" = tag ? tag : "",
		"self" = mine,
		"message" = msg)
	chat_log.len += 1
	chat_log[chat_log.len] = entry
	if(chat_log.len > chat_cap)
		// poda sem ``Cut`` (a semantica de fim inclusivo/exclusivo varia): sobra os ``chat_cap``
		var/list/keep = list()
		for(var/i = chat_log.len - chat_cap + 1, i <= chat_log.len, i++)
			keep.len += 1
			keep[keep.len] = chat_log[i]
		chat_log = keep
	return entry

// ``op=chat&since=<seq>`` devolve as falas com seq maior que ``since``, cortadas pela cauda
// em ``limit``. ``next`` e o cursor para a proxima leitura (maior seq do buffer).
/datum/ck3_remote/proc/chat_reply(list/p)
	var/since = spawn_num(p["since"])
	if(isnull(since) || since < 0)
		since = 0
	var/limit = spawn_num(p["limit"])
	if(isnull(limit) || limit <= 0)
		limit = 20
	if(limit > chat_cap)
		limit = chat_cap
	var/list/recent = list()
	// ``seq`` e monotono: acha o primeiro indice com seq > since e, dali, pega no maximo
	// ``limit`` itens ate o fim. Sem ``Cut`` e sem ``Insert`` (ambos com semantica
	// escorregadia no DM); so indice.
	var/start = chat_log.len + 1
	for(var/k = 1, k <= chat_log.len, k++)
		var/list/e = chat_log[k]
		if(e["seq"] > since)
			start = k
			break
	if(chat_log.len - start + 1 > limit)
		start = chat_log.len - limit + 1
	for(var/k = start, k <= chat_log.len, k++)
		recent.len += 1
		recent[recent.len] = chat_log[k]
	var/list/out = list(
		"ok" = "1",
		"schema" = "ck3.remote.chat/v1",
		"count" = "[recent.len]",
		"next" = "[chat_seq]",
		"total" = "[chat_log.len]",
		"cap" = "[chat_cap]")
	var/i = 0
	for(var/list/e in recent)
		i += 1
		out["l[i].seq"] = "[e["seq"]]"
		out["l[i].time"] = "[e["time"]]"
		out["l[i].channel"] = e["channel"]
		out["l[i].speaker"] = e["speaker"]
		out["l[i].tag"] = e["tag"]
		out["l[i].self"] = e["self"]
		out["l[i].message"] = e["message"]
	return list2params(out)

// ------------------------------------------------------------------ nascimento
// ADAPTE: o ``typepath`` do mob e do SEU codebase (/mob/living/carbon/human, /mob/living/simple_animal...).
/datum/ck3_remote/proc/spawn_turf(tx, ty, tz)
	if(!isnull(tx) && !isnull(ty) && !isnull(tz))
		var/turf/at = locate(tx, ty, tz)
		if(at)
			return at
	var/turf/first = locate(1, 1, 1)
	if(first)
		return first
	for(var/turf/T in world)
		if(T)
			return T
	return null

/datum/ck3_remote/proc/spawn_mob(typepath, tag, tx, ty, tz)
	var/path = text2path("[typepath]")
	if(!path || !ispath(path, /mob))
		return null
	var/turf/T = spawn_turf(tx, ty, tz)
	if(!T)
		return null
	var/mob/M = new path(T)
	if(!M)
		return null
	return list("mob" = M, "tag" = register_mob(M, tag))

/datum/ck3_remote/proc/spawn_num(v)
	// aceita numero (chamada direta no DM) ou texto (payload JSON da DLL); nulo = ausente
	if(isnull(v) || v == "")
		return null
	if(isnum(v))
		return v
	return text2num("[v]")

/datum/ck3_remote/proc/spawn_reply(list/p)
	if(!islist(p) || !p["type"])
		return ck3_remote_reply(0, "spawn sem type")
	var/tx = spawn_num(p["x"])
	var/ty = spawn_num(p["y"])
	var/tz = spawn_num(p["z"])
	var/res = spawn_mob(p["type"], p["tag"], tx, ty, tz)
	if(!res)
		return ck3_remote_reply(0, "spawn falhou: typepath ou turf invalido")
	var/mob/M = res["mob"]
	var/st = var_of(M, "stat", 0)
	return list2params(list(
		"ok" = "1",
		"schema" = "ck3.remote.agent/v1",
		"actor" = res["tag"],
		"name" = "[M.name]",
		"ref" = "\ref[M]",
		"stat" = isnull(st) ? "0" : "[st]"))

/datum/ck3_remote/proc/status_reply(list/p)
	var/tag = requested_actor(p)
	var/mob/M = actor_from(p)
	if(!M)
		return ck3_remote_reply(0, tag ? "ator desconhecido: [tag]" : "sem ator: defina ck3_remote().actor")
	var/list/st = status_of(M)
	st["ok"] = "1"
	return list2params(st)

/datum/ck3_remote/proc/act_reply(list/p)
	var/verb = lowertext("[p["verb"]]")
	if(!(verb in supported_verbs))
		return ck3_remote_reply(0, "unknown verb: [verb]")
	var/tag = requested_actor(p)
	var/mob/M = actor_from(p)
	if(!M)
		return ck3_remote_reply(0, tag ? "ator desconhecido: [tag]" : "sem ator: defina ck3_remote().actor")
	if(world.time < next_act_by[M])
		return ck3_remote_reply(0, "cooldown")
	var/err = do_verb(M, verb, p)
	if(err)
		return ck3_remote_reply(0, "[err]")
	next_act_by[M] = world.time + act_cooldown
	return ck3_remote_reply(1, "[verb] aceito")

// ------------------------------------------------------------------ estado (Mind/Needs)
/datum/ck3_remote/proc/status_of(mob/M)
	var/list/out = list()
	if(!ismob(M))
		return out
	var/tag = tags[M]
	if(tag)
		out["actor"] = tag
	out["name"] = "[M.name]"
	var/st = var_of(M, "stat", 0)
	out["stat"] = isnull(st) ? "0" : "[st]"
	for(var/field in list("health", "nutrition", "hydration", "mood"))
		var/v = var_of(M, field, null)
		if(!isnull(v))
			out[field] = "[v]"
	var/m = var_of(M, "mind", null)
	out["mind"] = m ? "1" : "0"
	// posicao no mapa (todo /atom tem x/y/z; vars[] evita erro se o fork renomear)
	for(var/axis in list("x", "y", "z"))
		var/c = M.vars[axis]
		if(!isnull(c))
			out[axis] = "[c]"
	out["chat"] = said[M] ? said[M] : ""
	return out

// ------------------------------------------------------------------ acoes
/datum/ck3_remote/proc/do_verb(mob/M, verb, list/p)
	switch(verb)
		if("heal")
			return do_heal(M, param_num(p, "amount", 10))
		if("feed")
			return do_feed(M, param_num(p, "amount", 50))
		if("rest")
			return do_rest(M, 1)
		if("follow")
			return do_follow(M, p["p.ref"])
		if("say")
			return do_say(M, p["p.text"])
		if("wait")
			return null
	return "verbo sem implementacao: [verb]"

/datum/ck3_remote/proc/param_num(list/p, key, default)
	var/v = p["p." + key]
	if(isnull(v) || v == "")
		return default
	var/n = text2num(v)
	return isnull(n) ? default : n

// ADAPTE: cada codebase tem um nome para "curar". A ordem abaixo cobre /tg/ e forks.
/datum/ck3_remote/proc/do_heal(mob/M, amount)
	if(!ismob(M))
		return "alvo nao e mob"
	if(amount <= 0)
		return "cura invalida"
	if(hascall(M, "heal_overall_damage"))
		call(M, "heal_overall_damage")(amount)
		return null
	if(hascall(M, "adjustBruteLoss"))
		call(M, "adjustBruteLoss")(-amount)
		return null
	return "este mob nao expoe proc de cura"

// ADAPTE: nutricao existe como var em quase todo fork; o proc varia.
/datum/ck3_remote/proc/do_feed(mob/M, amount)
	if(!ismob(M))
		return "alvo nao e mob"
	if(amount <= 0)
		return "quantidade invalida"
	if(hascall(M, "adjust_nutrition"))
		call(M, "adjust_nutrition")(amount)
		return null
	var/nut = var_of(M, "nutrition", null)
	if(isnull(nut))
		return "este mob nao tem nutricao"
	var/mx = var_of(M, "max_nutrition", null)
	var/target = nut + amount
	if(!isnull(mx) && mx > 0)
		target = min(target, mx)
	if(!set_var(M, "nutrition", target))
		return "este mob nao tem nutricao"
	return null

// ADAPTE: tg usa set_resting(); forks antigos usam a var ``resting``.
/datum/ck3_remote/proc/do_rest(mob/M, state)
	if(!ismob(M))
		return "alvo nao e mob"
	if(hascall(M, "set_resting"))
		call(M, "set_resting")(state ? 1 : 0)
		return null
	if(isnull(var_of(M, "resting", null)))
		return "este mob nao tem resting"
	set_var(M, "resting", state ? 1 : 0)
	return null

// seguir e do proprio BYOND (walk_to), entao nao depende do fork.
/datum/ck3_remote/proc/do_follow(mob/M, ref)
	if(!ismob(M))
		return "alvo nao e mob"
	var/mob/T = find_mob(ref)
	if(!T)
		return "alvo de follow nao encontrado: [ref]"
	if(T == M)
		return "seguir a si mesmo nao faz sentido"
	walk_to(M, T, 1, 2)
	return null

/datum/ck3_remote/proc/do_say(mob/M, text)
	if(!ismob(M))
		return "alvo nao e mob"
	if(!text)
		return "texto vazio"
	if(hascall(M, "say"))
		call(M, "say")("[text]")
		said[M] = "[text]"
		note_chat(M.name, "[text]", "say", M)   // entra na transcricao como self=1
		return null
	return "este mob nao pode falar"

// procura por ckey, nome exibido ou real_name (que nao existe em todo /mob)
/datum/ck3_remote/proc/find_mob(ref)
	if(!ref)
		return null
	ref = "[ref]"
	for(var/mob/M in world)
		var/real = var_of(M, "real_name", null)
		if(M.ckey == ref || M.name == ref || (!isnull(real) && real == ref))
			return M
	return null

// ------------------------------------------------------------------ atalho
// Do codigo do servidor: cria um individuo e devolve o mob (ou nulo).
/proc/ck3_spawn(typepath, tag, tx, ty, tz)
	return ck3_remote().spawn_mob(typepath, tag, tx, ty, tz)

// Do proc de fala do servidor: registra a fala para o Python ler (``op=chat``).
// Uma linha por saida de chat; ``from`` e o mob que falou (opcional).
/proc/ck3_note_chat(speaker, message, channel, atom/movable/from)
	return ck3_remote().note_chat(speaker, message, channel, from)

// ------------------------------------------------------------------ builtins
// A BYONDAPI (Byond_CallGlobalProc) so alcanca procs escritos em DM: os builtins
// text2path/lowertext/uppertext devolvem ``null`` quando chamados pelo pipe. Estes
// wrappers existem para o lado Python (``vm.call_global("ck3_text2path", ...)``),
// que assim tem a funcao nativa de volta — so em mundos que incluam este arquivo.
// Retornam texto para casar com o wire flat JSON (kind=str).
/proc/ck3_text2path(path)
	var/t = text2path("[path]")
	if(!t)
		return null
	return "[t]"

/proc/ck3_lowertext(text)
	return lowertext("[text]")

/proc/ck3_uppertext(text)
	return uppertext("[text]")
