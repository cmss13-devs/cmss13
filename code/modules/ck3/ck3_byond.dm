/*
	ck3_byond.dm - o lado DM da ponte DLL (modo A / BYONDAPI).

	Como funciona (sem porta fixa, sem offset, sem "abrir o daemon"):

		DM -- call_ext("ck3_byond","byond:Ck3Ping")() --> ck3_byond.dll (dentro do DreamDaemon)
		ck3_byond.dll -- named pipe \\.\pipe\ck3_byond_<pid>_<nonce> --> agente Python
		ck3_byond.dll -- Byond_ThreadSync -> /proc/ck3_bridge(op, payload) --> este arquivo

	A DLL NAO le memoria e NAO escreve memoria. Toda leitura/acao passa por
	/proc/ck3_bridge e desemboca no adaptador ``ck3_remote.dm`` (este arquivo apenas
	encaminha, entao as regras de permissao continuam num lugar so).

	LIGAR (uma linha no seu codigo-base, alem de adicionar este arquivo ao .dme):

		/world/New()
			ck3_byond_start()    // antes de ..() ou depois, tanto faz
			..()

	Se o seu /world/New ja existe, adicione APENAS a chamada acima nele. Nao defina
	um segundo /world/New neste arquivo (BYOND recusa definicao duplicada de proc).

	ONDE COLOCAR A DLL:

		Copien ck3_byond.dll (x86) para a pasta bin do BYOND, normalmente
		"C:\Program Files (x86)\BYOND\bin", ou para a pasta que o seu host usa para
		carregar bibliotecas nativas. O nome do arquivo tem de ser exatamente
		"ck3_byond.dll" porque e o primeiro argumento de call_ext().

	Sem a DLL instalada, call_ext() levanta erro de runtime na primeira chamada.
	Por isso a chamada fica num proc separado: basta remover a linha do /world/New
	para voltar ao servidor puro.

	CONTRATO devolvido por /proc/ck3_bridge (o mesmo de ck3_remote.dm):

		capabilities -> ok=1&schema=ck3.remote.caps/v1&game=...&verbs=...&status=...&roster=...&agents=...
		status       -> ok=1&actor=npc1&name=...&health=...&x=...&y=...&z=...&chat=...
		act          -> ok=1&message=<verbo>+aceito   ou   ok=0&error=...
		roster       -> ok=1&schema=ck3.remote.roster/v1&count=...&a1.actor=...&a1.name=...
		spawn        -> ok=1&schema=ck3.remote.agent/v1&actor=...&name=...&ref=...
		chat         -> ok=1&schema=ck3.remote.chat/v1&count=...&next=...&l1.speaker=...&l1.message=...
		                (leitura de prompt; ``since=<seq>`` pula o que ja foi lido)

	Toda operacao que age sobre um individuo aceita ``actor=<tag>``; sem ele vale o
	``ck3_remote().actor`` legado.
*/

#define CK3_BYOND_LIB "ck3_byond"

var/ck3_byond_loaded = 0

// ------------------------------------------------------------------ ciclo de vida
/proc/ck3_byond_start()
	if(ck3_byond_loaded)
		return "ok=1"
	var/r = "[call_ext(CK3_BYOND_LIB, "byond:Ck3Start")()]"
	ck3_byond_loaded = findtext(r, "ok=1") ? 1 : 0
	if(!ck3_byond_loaded)
		world.log << "ck3_byond: falha ao iniciar: [r]"
	return r

/proc/ck3_byond_stop()
	if(!ck3_byond_loaded)
		return "ok=1"
	ck3_byond_loaded = 0
	return "[call_ext(CK3_BYOND_LIB, "byond:Ck3Stop")()]"

/proc/ck3_byond_ping()
	return "[call_ext(CK3_BYOND_LIB, "byond:Ck3Ping")()]"

// teste manual, sem abrir o pipe: chama a ponte direto no thread do jogo
/proc/ck3_byond_bridge(op)
	return "[call_ext(CK3_BYOND_LIB, "byond:Ck3Bridge")("[op]")]"

// ------------------------------------------------------------------ ponte DLL -> adaptador
// A DLL monta ``payload`` como lista DM com os pares chave/valor do JSON da requisicao.
// ``op`` chega separado so para deixar o switch legivel.
//
// VM ops (vm.*) sao tratadas DIRETAMENTE pela DLL (nao passam pelo ck3_remote.dm).
// Encaminhamos para Ck3Bridge que roda no thread do jogo via Byond_ThreadSync.
/proc/ck3_bridge(op, list/payload)
	if(!op)
		return "ok=0&error=missing+op"

	// VM ops -> delega para a DLL (executa na VM, thread-safe via Byond_ThreadSync)
	if(op.Find("vm.") == 1)
		return "[call_ext(CK3_BYOND_LIB, "byond:Ck3Bridge")("[op]")]" + JoinParams(payload)

	var/datum/ck3_remote/r = ck3_remote()
	if(!r)
		return "ok=0&error=ck3_remote+indisponivel"
	switch(op)
		if("capabilities")
			return r.caps_reply()
		if("status")
			return r.status_reply(payload)
		if("act")
			return r.act_reply(payload)
		if("roster")
			return r.roster_reply()
		if("spawn")
			return r.spawn_reply(payload)
		if("chat")
			return r.chat_reply(payload)
	return "ok=0&error=unknown+op"

// Converte a lista DM (pares chave/valor) em string "chave1=valor1&chave2=valor2..."
/proc/JoinParams(list/payload)
	var/out = ""
	for(var/i in payload)
		var/k = payload[i]
		if(k && i)
			if(out) out += "&"
			out += "[url_encode(i)]=[url_encode(k)]"
	return out
