import json, sys

E = []
def ex(id, name, aliases, group, equip, symbol, setup, steps, errors):
    E.append(dict(id=id, name=name, aliases=aliases, muscleGroup=group, equipment=equip,
                  symbol=symbol, setup=setup, steps=steps, commonErrors=errors))

ST = "figure.strengthtraining.traditional"
FS = "figure.strengthtraining.functional"
CORE = "figure.core.training"
CROSS = "figure.cross.training"

# Peito
ex("supino-reto-barra", "Supino reto com barra", ["supino reto", "supino reto barra", "supino barra"], "Peito", "Barra e banco reto", ST,
   ["Deite no banco com os olhos abaixo da barra.", "Pés firmes no chão, escápulas juntas e peito aberto.", "Pegada um pouco mais larga que os ombros."],
   ["Tire a barra do suporte e posicione-a acima do peito.", "Desça controlando até encostar de leve no meio do peito.", "Empurre de volta sem travar os cotovelos."],
   ["Quicar a barra no peito", "Tirar o quadril do banco", "Abrir os cotovelos a 90°"])
ex("supino-reto-halteres", "Supino reto com halteres", ["supino reto halteres", "supino halteres"], "Peito", "Halteres e banco reto", ST,
   ["Sente com os halteres nas coxas e deite levando-os ao peito.", "Pés firmes, escápulas juntas."],
   ["Comece com os braços estendidos acima do peito.", "Desça até os halteres ficarem na linha do peito.", "Empurre para cima soltando o ar."],
   ["Descer rápido demais", "Cotovelos totalmente abertos", "Arquear demais a lombar"])
ex("supino-inclinado-halteres", "Supino inclinado com halteres", ["supino inclinado halteres", "supino 45 halteres", "supino inclinado"], "Peito", "Halteres e banco inclinado", ST,
   ["Encosto do banco entre 30° e 45°.", "Sente com os halteres nas coxas e leve-os ao peito ao deitar.", "Pés firmes, costas e cabeça apoiadas, escápulas juntas."],
   ["Comece com os braços estendidos acima do peito.", "Desça em cerca de 2 segundos até a linha do peito, cotovelos a 45–60° do corpo.", "Empurre para cima soltando o ar, sem travar os cotovelos."],
   ["Tirar o quadril do banco", "Usar impulso na subida", "Abrir os cotovelos a 90°", "Carga alta demais"])
ex("supino-inclinado-barra", "Supino inclinado com barra", ["supino inclinado barra"], "Peito", "Barra e banco inclinado", ST,
   ["Banco inclinado a 30–45°.", "Pegada um pouco mais larga que os ombros."],
   ["Desça a barra até a parte alta do peito.", "Empurre de volta em linha reta."],
   ["Descer a barra no pescoço", "Tirar o quadril do banco"])
ex("crucifixo-halteres", "Crucifixo com halteres", ["crucifixo", "crucifixo reto", "fly"], "Peito", "Halteres e banco", ST,
   ["Deite com os halteres acima do peito, palmas frente a frente.", "Cotovelos levemente dobrados."],
   ["Abra os braços em arco até sentir o peito alongar.", "Feche o arco contraindo o peito."],
   ["Esticar totalmente os cotovelos", "Descer abaixo da linha do ombro"])
ex("crossover", "Crossover", ["crossover", "cross over", "peitoral cross", "voador cross"], "Peito", "Cross (polias)", ST,
   ["Polias altas, um pé à frente, tronco levemente inclinado."],
   ["Puxe as alças em arco até as mãos se encontrarem à frente do corpo.", "Volte devagar até sentir o peito alongar."],
   ["Puxar com os braços em vez do peito", "Balançar o tronco"])
ex("peck-deck", "Voador (peck deck)", ["voador", "peck deck", "fly maquina"], "Peito", "Máquina", ST,
   ["Ajuste o banco para as alças ficarem na altura do peito."],
   ["Feche os braços contraindo o peito.", "Volte devagar sem deixar o peso bater."],
   ["Ombros subindo para as orelhas", "Voltar rápido demais"])

# Pernas
ex("cadeira-abdutora", "Cadeira abdutora", ["cadeira abdutora", "abdutora", "abducao quadril"], "Glúteos", "Máquina", FS,
   ["Sente com as costas apoiadas e as pernas encostadas nas almofadas."],
   ["Abra as pernas para os lados contraindo o glúteo.", "Volte devagar sem deixar as placas baterem."],
   ["Usar impulso", "Inclinar o tronco para frente sem orientação"])
ex("cadeira-adutora", "Cadeira adutora", ["cadeira adutora", "adutora"], "Pernas", "Máquina", FS,
   ["Sente com as costas apoiadas e as pernas abertas nas almofadas."],
   ["Feche as pernas contraindo a parte interna da coxa.", "Abra devagar."],
   ["Abrir além do confortável", "Soltar o peso na volta"])
ex("cadeira-extensora", "Cadeira extensora", ["cadeira extensora", "extensora"], "Quadríceps", "Máquina", FS,
   ["Joelho alinhado com o eixo da máquina, rolo acima do tornozelo."],
   ["Estenda as pernas até quase travar.", "Desça controlando."],
   ["Chutar o peso", "Tirar o quadril do banco"])
ex("mesa-flexora", "Mesa flexora", ["mesa flexora", "flexora", "cadeira flexora"], "Posterior de coxa", "Máquina", FS,
   ["Deite de bruços, joelho na beira do banco, rolo acima do calcanhar."],
   ["Flexione os joelhos trazendo o rolo em direção ao glúteo.", "Volte devagar."],
   ["Levantar o quadril", "Descer rápido"])
ex("leg-press", "Leg press 45°", ["leg press", "leg 45", "leg press 45"], "Pernas", "Máquina", FS,
   ["Costas e quadril apoiados, pés na largura dos ombros na plataforma."],
   ["Destrave e desça até os joelhos formarem cerca de 90°.", "Empurre sem travar os joelhos."],
   ["Tirar o quadril do encosto", "Joelhos caindo para dentro", "Travar os joelhos no alto"])
ex("agachamento-livre", "Agachamento livre", ["agachamento", "agachamento livre", "agachamento barra"], "Pernas", "Barra", FS,
   ["Barra apoiada no trapézio, pés na largura dos ombros."],
   ["Desça levando o quadril para trás, como se fosse sentar.", "Suba empurrando o chão, joelhos alinhados com os pés."],
   ["Arredondar as costas", "Joelhos para dentro", "Tirar o calcanhar do chão"])
ex("agachamento-smith", "Agachamento no Smith", ["agachamento smith", "smith"], "Pernas", "Smith", FS,
   ["Barra no trapézio, pés um pouco à frente da linha do corpo."],
   ["Desça até as coxas ficarem paralelas ao chão.", "Suba sem travar os joelhos."],
   ["Joelhos para dentro", "Descer sem controle"])
ex("afundo", "Afundo", ["afundo", "passada", "avanco"], "Pernas", "Halteres ou peso do corpo", FS,
   ["Em pé, um pé à frente e outro atrás, tronco ereto."],
   ["Desça até o joelho de trás quase tocar o chão.", "Suba empurrando com a perna da frente."],
   ["Joelho da frente para dentro", "Tronco inclinado demais"])
ex("subida-step", "Subida no step", ["subida no step", "subida step", "step", "subida banco"], "Pernas e glúteos", "Step ou banco", FS,
   ["De frente para o step, pode segurar halteres ao lado do corpo."],
   ["Apoie o pé inteiro no step e suba empurrando com essa perna.", "Desça controlando e repita (alterne ou faça um lado de cada vez)."],
   ["Dar impulso com a perna de baixo", "Joelho caindo para dentro"])
ex("elevacao-pelvica", "Elevação pélvica", ["elevacao pelvica", "elevacao de quadril", "hip thrust", "ponte"], "Glúteos", "Barra, banco ou solo", FS,
   ["Costas apoiadas no banco (ou no chão), pés firmes, joelhos dobrados."],
   ["Suba o quadril contraindo o glúteo até alinhar tronco e coxas.", "Desça devagar."],
   ["Arquear a lombar no alto", "Empurrar com a ponta dos pés"])
ex("panturrilha-em-pe", "Panturrilha em pé", ["panturrilha", "panturrilha em pe", "gemeos"], "Panturrilha", "Máquina ou step", FS,
   ["Ponta dos pés na borda do step ou da máquina."],
   ["Suba na ponta dos pés o máximo possível.", "Desça alongando a panturrilha."],
   ["Movimento curto demais", "Dobrar os joelhos para ajudar"])

# Ombros
ex("elevacao-lateral", "Elevação lateral", ["elevacao lateral", "elevacao lateral halteres"], "Ombros", "Halteres", ST,
   ["Em pé, joelhos levemente flexionados, halteres ao lado do corpo.", "Tronco levemente inclinado à frente, abdômen firme."],
   ["Com cotovelos levemente dobrados, suba os braços para os lados até a altura dos ombros.", "Cotovelos acompanham ou ficam um pouco acima das mãos.", "Desça devagar, em cerca de 2 segundos."],
   ["Dar impulso com o corpo", "Encolher os ombros", "Subir acima da linha dos ombros", "Carga alta demais"])
ex("elevacao-frontal", "Elevação frontal", ["elevacao frontal", "elevacao frontal halteres"], "Ombros", "Halteres", ST,
   ["Em pé, halteres à frente das coxas, palmas para o corpo."],
   ["Suba os braços à frente até a altura dos ombros.", "Desça devagar; pode alternar os braços."],
   ["Jogar o corpo para trás", "Subir acima dos ombros"])
ex("desenvolvimento-halteres", "Desenvolvimento com halteres", ["desenvolvimento", "desenvolvimento halteres", "desenvolvimento ombro"], "Ombros", "Halteres e banco", ST,
   ["Sentado com encosto reto, halteres na altura das orelhas."],
   ["Empurre os halteres para cima até quase estender os braços.", "Desça até a altura das orelhas."],
   ["Arquear a lombar", "Bater os halteres no alto"])
ex("encolhimento", "Encolhimento", ["encolhimento", "trapezio"], "Trapézio", "Halteres ou barra", ST,
   ["Em pé, braços estendidos segurando o peso."],
   ["Suba os ombros em direção às orelhas.", "Desça devagar."],
   ["Girar os ombros", "Dobrar os cotovelos"])

# Braços
ex("triceps-pulley", "Tríceps na polia (pulley)", ["triceps cross", "triceps pulley", "triceps polia", "triceps corda", "triceps barra"], "Tríceps", "Polia alta", ST,
   ["De frente para a polia alta, perto do aparelho.", "Joelhos levemente flexionados, tronco um pouco inclinado.", "Cotovelos colados ao corpo e parados."],
   ["Comece com os antebraços paralelos ao chão.", "Empurre para baixo até estender totalmente os braços.", "Volte devagar sem os cotovelos subirem."],
   ["Afastar os cotovelos do corpo", "Usar o peso do corpo", "Subir a barra até o rosto"])
ex("triceps-frances", "Tríceps francês", ["triceps frances", "frances"], "Tríceps", "Halter", ST,
   ["Sentado ou em pé, segure um halter acima da cabeça com as duas mãos."],
   ["Desça o halter atrás da cabeça dobrando os cotovelos.", "Estenda os braços de volta."],
   ["Abrir os cotovelos", "Arquear a lombar"])
ex("triceps-testa", "Tríceps testa", ["triceps testa", "testa"], "Tríceps", "Barra W ou halteres", ST,
   ["Deitado, braços estendidos acima do peito."],
   ["Dobre os cotovelos levando a barra em direção à testa.", "Estenda de volta mantendo os cotovelos parados."],
   ["Abrir os cotovelos", "Mexer os ombros"])
ex("rosca-alternada", "Rosca bíceps alternada com halteres", ["rosca biceps alternada", "rosca alternada", "rosca biceps alternada halteres"], "Bíceps", "Halteres", ST,
   ["Em pé, halteres ao lado do corpo, cotovelos colados ao tronco."],
   ["Suba um halter girando a palma para cima.", "Desça devagar e alterne o braço."],
   ["Balançar o corpo", "Cotovelo indo para frente"])
ex("rosca-direta-barra", "Rosca bíceps com barra", ["rosca biceps barra", "rosca direta", "rosca barra", "rosca direta barra"], "Bíceps", "Barra", ST,
   ["Em pé, pegada na largura dos ombros, palmas para frente."],
   ["Suba a barra dobrando os cotovelos, que ficam parados ao lado do corpo.", "Desça devagar até quase estender."],
   ["Jogar o tronco para trás", "Cotovelos indo para frente"])
ex("rosca-martelo", "Rosca martelo", ["rosca martelo", "martelo"], "Bíceps", "Halteres", ST,
   ["Em pé, palmas viradas para o corpo."],
   ["Suba os halteres mantendo a pegada neutra.", "Desça devagar."],
   ["Balançar o corpo", "Girar os punhos"])

# Costas
ex("puxada-frente-aberta", "Puxada pela frente (pegada aberta)", ["puxada frente", "puxada pela frente aberta", "puxada alta", "pulldown", "puxada aberta"], "Costas", "Pulley alto", ST,
   ["Ajuste o apoio das coxas.", "Pegada bem mais larga que os ombros, palmas para frente.", "Tronco levemente inclinado para trás, peito aberto."],
   ["Puxe a barra até a parte alta do peito, levando os cotovelos para baixo e para trás.", "Junte as escápulas no final.", "Volte devagar até quase estender os braços."],
   ["Puxar atrás da nuca", "Balançar o tronco", "Puxar só com os braços"])
ex("puxada-triangulo", "Puxada com triângulo", ["puxada triangulo", "puxada fechada"], "Costas", "Pulley alto", ST,
   ["Encaixe o triângulo e sente com as coxas presas."],
   ["Puxe até a parte alta do peito.", "Volte controlando."],
   ["Inclinar demais o tronco", "Puxar com os braços"])
ex("remada-unilateral", "Remada unilateral com halter (serrote)", ["remada unilateral halteres", "remada unilateral", "serrote"], "Costas", "Halter e banco", ST,
   ["Joelho e mão do mesmo lado apoiados no banco.", "Tronco quase paralelo ao chão, costas retas.", "Halter na outra mão, braço estendido."],
   ["Puxe o halter em direção ao quadril, cotovelo rente ao corpo.", "Aperte as costas no topo.", "Desça devagar e troque de lado ao fim das repetições."],
   ["Girar o tronco", "Arredondar a lombar", "Puxar só com o braço"])
ex("remada-baixa", "Remada baixa", ["remada baixa", "remada sentada", "remada triangulo"], "Costas", "Polia baixa", ST,
   ["Sentado, pés apoiados, joelhos levemente dobrados, coluna ereta."],
   ["Puxe o triângulo até o abdômen juntando as escápulas.", "Volte estendendo os braços sem curvar as costas."],
   ["Balançar o tronco", "Arredondar as costas"])
ex("remada-curvada", "Remada curvada", ["remada curvada", "remada barra"], "Costas", "Barra", ST,
   ["Tronco inclinado à frente, costas retas, joelhos dobrados."],
   ["Puxe a barra até o abdômen.", "Desça controlando."],
   ["Arredondar a lombar", "Levantar o tronco a cada repetição"])

# Abdômen
ex("abdominal-supra", "Abdominal supra", ["abdominal supra", "abdominal", "crunch", "supra"], "Abdômen", "Solo ou colchonete", CORE,
   ["Deitado, joelhos dobrados, pés no chão, mãos atrás da cabeça ou no peito."],
   ["Suba o tronco tirando as escápulas do chão, soltando o ar.", "Desça devagar."],
   ["Puxar o pescoço com as mãos", "Subir com impulso"])
ex("elevacao-pernas", "Elevação de pernas", ["elevacao de pernas", "elevacao pernas", "abdominal infra", "infra"], "Abdômen", "Solo ou colchonete", CORE,
   ["Deitado, mãos ao lado do corpo ou sob o quadril, pernas estendidas."],
   ["Suba as pernas até formar 90° com o tronco.", "Desça devagar sem encostar os pés no chão."],
   ["Tirar a lombar do chão", "Descer rápido"])
ex("prancha", "Prancha", ["prancha", "prancha isometrica"], "Abdômen", "Solo", CORE,
   ["Antebraços no chão, cotovelos abaixo dos ombros."],
   ["Mantenha o corpo reto da cabeça aos pés, abdômen contraído.", "Segure pelo tempo indicado respirando normalmente."],
   ["Quadril alto ou caído", "Prender a respiração"])

ids = [e["id"] for e in E]
assert len(ids) == len(set(ids))
json.dump(E, open(sys.argv[1], "w", encoding="utf-8"), ensure_ascii=False, indent=2)
print(len(E), "exercícios")
