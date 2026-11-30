---
layout: default
title: Aula — Como um port é feito
permalink: /aula/
description: "Aula completa e sem nome de jogo. Pastas, etapas, plugins, tilemap, dicionário técnico e a runtime pmjs explicados do zero."
---

<section class="hero aula-hero" id="inicio">
  <p class="eyebrow">Aula completa · RPG Maker MV/MZ + pmjs</p>
  <h1>Aula<span>Como um port é feito</span></h1>
  <p class="lede">O tutorial ensina a <strong>fazer</strong>. Esta aula ensina a <strong>entender</strong>. Aqui cada pasta, cada
  plugin, cada quadradinho do cenário e cada termo técnico é explicado do zero — para você de fato aprender como um
  port nasce, e não só decorar um comando.</p>
  <div class="actions">
    <a class="btn btn-primary" href="#capitulos">Ver os 12 capítulos</a>
    <a class="btn btn-ghost" href="{{ site.github.repository_url }}/blob/main/docs/AULA.md">Abrir no GitHub <span aria-hidden="true">↗</span></a>
  </div>
  <p class="hero-meta">12 capítulos · <span>dicionário técnico completo</span> · 8 etapas comentadas · sem nome de jogo</p>
</section>

<section class="section" id="capitulos">
  <div class="section-head"><span class="idx">01</span><h2>O caminho da aula</h2></div>
  <p>Leia em ordem. Cada capítulo responde uma pergunta que aparece na prática quando você gera um port.</p>
  <div class="toc-grid">
    <a class="toc-item" href="#aula-1"><span class="toc-no">01</span><span>O que é um port, afinal</span></a>
    <a class="toc-item" href="#aula-2"><span class="toc-no">02</span><span>As três camadas de um port</span></a>
    <a class="toc-item" href="#aula-3"><span class="toc-no">03</span><span>O mapa de pastas, uma a uma</span></a>
    <a class="toc-item" href="#aula-4"><span class="toc-no">04</span><span>A montagem, passo a passo</span></a>
    <a class="toc-item" href="#aula-5"><span class="toc-no">05</span><span>O que é a runtime <code>pmjs</code></span></a>
    <a class="toc-item" href="#aula-6"><span class="toc-no">06</span><span>Plugins: por que quebram</span></a>
    <a class="toc-item" href="#aula-7"><span class="toc-no">07</span><span>Tela, tiles e CG</span></a>
    <a class="toc-item" href="#aula-8"><span class="toc-no">08</span><span>Controles e saves</span></a>
    <a class="toc-item" href="#aula-9"><span class="toc-no">09</span><span>Para que tipo de projeto serve</span></a>
    <a class="toc-item" href="#aula-10"><span class="toc-no">10</span><span>Como ler um log como um técnico</span></a>
    <a class="toc-item" href="#aula-11"><span class="toc-no">11</span><span>Dicionário dos termos técnicos</span></a>
    <a class="toc-item" href="#aula-12"><span class="toc-no">12</span><span>Exercícios para fixar</span></a>
  </div>
</section>

<section class="section">
  <div class="section-head"><span class="idx">02</span><h2>A linha do tempo da montagem</h2></div>
  <p>Oito etapas. Cada uma aparece no log como <code>[n/8]</code> — ler o log é ler a história do port.</p>
  <div class="timeline">
    <div class="tl-step"><span class="tl-no">1</span><div><h3>Origem</h3><p>Extrair <code>assets/www/</code> e detectar MV (<code>rpg_core.js</code>) ou MZ (<code>rmmz_core.js</code>).</p></div></div>
    <div class="tl-step"><span class="tl-no">2</span><div><h3>Normalização</h3><p>Padronizar pastas, limpar sobras e auditar criptografia — sem descriptografar.</p></div></div>
    <div class="tl-step"><span class="tl-no">3</span><div><h3>Imagens</h3><p>Conferir a assinatura real dos PNGs e converter <code>.webp</code> quando preciso.</p></div></div>
    <div class="tl-step"><span class="tl-no">4</span><div><h3>Configuração</h3><p>Ajustar <code>System.json</code>, <code>pmjs.config.json</code>, plugins e o modo nativo MZ.</p></div></div>
    <div class="tl-step"><span class="tl-no">5</span><div><h3>Extras</h3><p><code>--diag</code> mede FPS; <code>--intro</code> liga a abertura com mídia sua.</p></div></div>
    <div class="tl-step"><span class="tl-no">6</span><div><h3>Controles</h3><p>Gerar o <code>game.gptk</code> que traduz os botões do console.</p></div></div>
    <div class="tl-step"><span class="tl-no">7</span><div><h3>Lançador</h3><p>Escrever o <code>.sh</code> que inicia a runtime <code>pmjs</code>.</p></div></div>
    <div class="tl-step"><span class="tl-no">8</span><div><h3>Auditoria</h3><p>Confirmar o Guardian e registrar plugins bloqueados na memória do PortLans.</p></div></div>
  </div>
</section>

<section class="section">
  <div class="section-head"><span class="idx">03</span><h2>Amostras do dicionário</h2></div>
  <p>Seis palavras que aparecem sempre. O dicionário completo está no <a href="#aula-11">capítulo 11</a>.</p>
  <div class="dict-grid">
    <div class="dict-item"><span class="dict-term">pmjs</span><span class="dict-tag">Runtime</span><p class="dict-def">Executador de JavaScript para exports web de MV/MZ. Menor que um navegador, feito para 1 GB de RAM.</p></div>
    <div class="dict-item"><span class="dict-term">tileSize</span><span class="dict-tag">Modo nativo</span><p class="dict-def">Tamanho do quadradinho do cenário. Passa de 48 para 30 para você ver mais mapa sem piscar o piso.</p></div>
    <div class="dict-item"><span class="dict-term">NEAREST</span><span class="dict-tag">Piso</span><p class="dict-def">Modo de ampliar que copia o ponto mais próximo. Mantém pixels exatos e evita reamostragem.</p></div>
    <div class="dict-item"><span class="dict-term">polyfill</span><span class="dict-tag">Plugins</span><p class="dict-def">Código que implementa uma função que a runtime não tem, como <code>Element.dataset</code>.</p></div>
    <div class="dict-item"><span class="dict-term">status:false</span><span class="dict-tag">Correção</span><p class="dict-def">Plugin desligado no manifesto. O arquivo continua no disco — nada é apagado.</p></div>
    <div class="dict-item"><span class="dict-term">squashfs</span><span class="dict-tag">Runtime</span><p class="dict-def">Formato de imagem de sistema usado pela runtime. Você fornece; o repo não inclui.</p></div>
  </div>
</section>

<section class="section" id="mais">
  <div class="section-head"><span class="idx">→</span><h2>Continuar no GitHub</h2></div>
  <div class="links">
    <a class="link-item" href="{{ site.github.repository_url }}/blob/main/docs/AULA.md"><span>Aula em Markdown</span><span class="arrow">↗</span></a>
    <a class="link-item" href="{{ site.github.repository_url }}/blob/main/docs/COMO-FUNCIONA.md"><span>Resumo das 8 etapas</span><span class="arrow">↗</span></a>
    <a class="link-item" href="{{ site.github.repository_url }}/blob/main/docs/CORRECAO-AUTOMATICA.md"><span>Bloqueio de plugins por log</span><span class="arrow">↗</span></a>
    <a class="link-item" href="{{ site.github.repository_url }}/issues"><span>Relatar um problema</span><span class="arrow">↗</span></a>
    <a class="link-item" href="{{ site.github.repository_url }}/releases/latest"><span>Release mais recente</span><span class="arrow">↗</span></a>
    <a class="link-item" href="{{ site.baseurl }}/"><span>Voltar ao início</span><span class="arrow">↗</span></a>
  </div>
</section>

<div class="doc-header">Aula completa — texto integral</div>

<div class="doc-body" markdown="1">

{% include_relative docs/AULA.md %}

</div>
