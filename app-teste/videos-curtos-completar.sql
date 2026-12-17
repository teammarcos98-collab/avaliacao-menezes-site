-- Videos curtos (<=60s) + completar faltantes - MM Team - 17/12/2026
-- Regra Marcos: so explicacao rapida, Shorts sem legenda pessoa real/boneco anatomico, sem personagem IA falando.
-- Duracoes conferidas nos metadados publicos do YouTube (lengthSeconds) em 17/12/2026.
-- Reconstrucao local dos SQLs: 752 exercicios, 721 com video, 31 sem; 52 videos unicos >60s afetando 120 exercicios.
-- Banco real antes: 752, 710 com video, 42 sem (diferenca de 11 vs reconstrucao; nomes desses 11 nao constam nos SQLs locais).
-- NAO executado em producao. Idempotente nas secoes 2 e 3.

-- 1) Substituir videos >60s (e 1 indisponivel) por Short <=60s adequado/movimento-base
update public.exercises set video_url='https://www.youtube.com/shorts/Yit2MrzeL_8' where name='Agachamento búlgaro';
update public.exercises set video_url='https://www.youtube.com/shorts/zoisCtp--6Q' where name='Esteira inclinada';
update public.exercises set video_url='https://www.youtube.com/shorts/p7BTdiCAqMM' where name='Flexão declinada';
update public.exercises set video_url='https://www.youtube.com/shorts/p7BTdiCAqMM' where name='Flexão com pés elevados';
update public.exercises set video_url='https://www.youtube.com/shorts/p7BTdiCAqMM' where name='Flexão aberta';
update public.exercises set video_url='https://www.youtube.com/shorts/p7BTdiCAqMM' where name='Flexão arqueiro';
update public.exercises set video_url='https://www.youtube.com/shorts/p7BTdiCAqMM' where name='Flexão unilateral assistida';
update public.exercises set video_url='https://www.youtube.com/shorts/Esm3Nhe5OPs' where name='Leg press 45°';
update public.exercises set video_url='https://www.youtube.com/shorts/xp00g1z1S6Q' where name='Stiff com barra';
update public.exercises set video_url='https://www.youtube.com/shorts/AmGumg-RF1U' where name='Box jump (salto na caixa)';
update public.exercises set video_url='https://www.youtube.com/shorts/hAMcfubonDc' where name='Pulldown com braço estendido';
update public.exercises set video_url='https://www.youtube.com/shorts/SuDfDfwzMw0' where name='Paralelas';
update public.exercises set video_url='https://www.youtube.com/shorts/AcuUB83TykQ' where name='Remada renegada';
update public.exercises set video_url='https://www.youtube.com/shorts/zHVPvk8jyd0' where name='Bi-set tríceps pulley e testa';
update public.exercises set video_url='https://www.youtube.com/shorts/zHVPvk8jyd0' where name='Tri-set tríceps pulley francês e coice';
update public.exercises set video_url='https://www.youtube.com/shorts/Xpaob0B8qjY' where name='Press JM com barra';
update public.exercises set video_url='https://www.youtube.com/shorts/Xpaob0B8qjY' where name='Press Tate com halteres';
update public.exercises set video_url='https://www.youtube.com/shorts/c3godnVVGSo' where name='Remo ergométrico';
update public.exercises set video_url='https://www.youtube.com/shorts/p7BTdiCAqMM' where name='Flexão fechada para tríceps';
update public.exercises set video_url='https://www.youtube.com/shorts/PmkI-T1qMwA' where name='Bi-set encolhimento e face pull';
update public.exercises set video_url='https://www.youtube.com/shorts/dPfdCNWCoeQ' where name='Retração escapular sentado na polia';
update public.exercises set video_url='https://www.youtube.com/shorts/fGNyGo1x1Jo' where name='Mountain climber';
update public.exercises set video_url='https://www.youtube.com/shorts/pJ7BEbp4uYc' where name='Battle ropes (corda naval)';
update public.exercises set video_url='https://www.youtube.com/shorts/5YC67yVpBGE' where name='Puxada supinada';
update public.exercises set video_url='https://www.youtube.com/shorts/8dOcnCAeUrQ' where name='Supino reto com halteres';
update public.exercises set video_url='https://www.youtube.com/shorts/8dOcnCAeUrQ' where name='Supino reto com halteres pegada neutra';
update public.exercises set video_url='https://www.youtube.com/shorts/8dOcnCAeUrQ' where name='Supino drop-set com halteres';
update public.exercises set video_url='https://www.youtube.com/shorts/czo8rlr57uY' where name='Rosca pronada com halteres';
update public.exercises set video_url='https://www.youtube.com/shorts/czo8rlr57uY' where name='Rosca inversa na polia';
update public.exercises set video_url='https://www.youtube.com/shorts/czo8rlr57uY' where name='Rosca inversa com barra W';
update public.exercises set video_url='https://www.youtube.com/shorts/rmODCkCqrQM' where name='Burpee';
update public.exercises set video_url='https://www.youtube.com/shorts/Sa3Jj08Z6Uw' where name='Stiff com halteres';
update public.exercises set video_url='https://www.youtube.com/shorts/RJY86NQVtU4' where name='Pistol squat assistido';
update public.exercises set video_url='https://www.youtube.com/shorts/a0Eqd_3UUF0' where name='Levantamento terra sumô';
update public.exercises set video_url='https://www.youtube.com/shorts/a0Eqd_3UUF0' where name='Levantamento terra com halteres';
update public.exercises set video_url='https://www.youtube.com/shorts/a0Eqd_3UUF0' where name='Levantamento terra com kettlebell';
update public.exercises set video_url='https://www.youtube.com/shorts/ya-9HpOWVPc' where name='Agachamento sumô com kettlebell';
update public.exercises set video_url='https://www.youtube.com/shorts/dg84J-cVn04' where name='Abdominal infra (elevação de pernas)';
update public.exercises set video_url='https://www.youtube.com/shorts/jEQvx3YWJts' where name='Abdominal remador';
update public.exercises set video_url='https://www.youtube.com/shorts/1N2wbWQhQBY' where name='Abdominal bicicleta';
update public.exercises set video_url='https://www.youtube.com/shorts/1N2wbWQhQBY' where name='Abdominal bicicleta com pausa';
update public.exercises set video_url='https://www.youtube.com/shorts/jEQvx3YWJts' where name='Abdominal 21 supra infra e oblíquo';
update public.exercises set video_url='https://www.youtube.com/shorts/Pia6P1r1iq4' where name='Hack machine';
update public.exercises set video_url='https://www.youtube.com/shorts/Pia6P1r1iq4' where name='Hack machine unilateral';
update public.exercises set video_url='https://www.youtube.com/shorts/gY6TN17mfOI' where name='Rosca martelo inclinada';
update public.exercises set video_url='https://www.youtube.com/shorts/gY6TN17mfOI' where name='Rosca inclinada martelo';
update public.exercises set video_url='https://www.youtube.com/shorts/dg84J-cVn04' where name='Crunch reverso';
update public.exercises set video_url='https://www.youtube.com/shorts/g0odpZGb7rQ' where name='Torção com medicine ball';
update public.exercises set video_url='https://www.youtube.com/shorts/ur7x6DQyDMw' where name='Thruster com halteres';
update public.exercises set video_url='https://www.youtube.com/shorts/FmkbBfrG8F4' where name='Encolhimento com halteres';
update public.exercises set video_url='https://www.youtube.com/shorts/czo8rlr57uY' where name='Rosca inversa com barra';
update public.exercises set video_url='https://www.youtube.com/shorts/O7y0MQBM9p4' where name='Panturrilha tibial anterior';
update public.exercises set video_url='https://www.youtube.com/shorts/O7y0MQBM9p4' where name='Elevação tibial encostado na parede';
update public.exercises set video_url='https://www.youtube.com/shorts/w0OH_C6166M' where name='Puxar trenó';
update public.exercises set video_url='https://www.youtube.com/shorts/6q2n6pxG7jE' where name='Pallof press na polia';
update public.exercises set video_url='https://www.youtube.com/shorts/6q2n6pxG7jE' where name='Pallof press com elástico';
update public.exercises set video_url='https://www.youtube.com/shorts/MWx_HW_PyqM' where name='Tríceps francês com halter';
update public.exercises set video_url='https://www.youtube.com/shorts/MWx_HW_PyqM' where name='Tríceps francês com barra W';
update public.exercises set video_url='https://www.youtube.com/shorts/MWx_HW_PyqM' where name='Tríceps francês sentado com halter';
update public.exercises set video_url='https://www.youtube.com/shorts/MWx_HW_PyqM' where name='Tríceps francês com kettlebell';
update public.exercises set video_url='https://www.youtube.com/shorts/m-QZ_LQUZc4' where name='Pular corda';
update public.exercises set video_url='https://www.youtube.com/shorts/Ha8qQCDR0NA' where name='Panturrilha no leg press';
update public.exercises set video_url='https://www.youtube.com/shorts/DMc6yGevLwE' where name='Crucifixo inverso na máquina';
update public.exercises set video_url='https://www.youtube.com/shorts/w4ELkASdnkU' where name='Bike ergométrica';
update public.exercises set video_url='https://www.youtube.com/shorts/w4ELkASdnkU' where name='Bike intervalada';
update public.exercises set video_url='https://www.youtube.com/shorts/zHVPvk8jyd0' where name='Tríceps pulley com corda';
update public.exercises set video_url='https://www.youtube.com/shorts/dxgPmhZIVbw' where name='Elevação lateral na polia';
update public.exercises set video_url='https://www.youtube.com/shorts/oRp2pifaslI' where name='Corrida estacionária';
update public.exercises set video_url='https://www.youtube.com/shorts/eEsrTM8HcrE' where name='Agilidade escada no chão';
update public.exercises set video_url='https://www.youtube.com/shorts/UKwkChzThig' where name='Peck deck (voador)';
update public.exercises set video_url='https://www.youtube.com/shorts/UKwkChzThig' where name='Crucifixo na máquina unilateral';
update public.exercises set video_url='https://www.youtube.com/shorts/UKwkChzThig' where name='Crucifixo declinado com halteres';
update public.exercises set video_url='https://www.youtube.com/shorts/Esm3Nhe5OPs' where name='Bi-set leg press e extensora';
update public.exercises set video_url='https://www.youtube.com/shorts/ydraUb3D41E' where name='Sprint curto';
update public.exercises set video_url='https://www.youtube.com/shorts/p7BTdiCAqMM' where name='Flexão diamante';
update public.exercises set video_url='https://www.youtube.com/shorts/p7BTdiCAqMM' where name='Flexão fechada';
update public.exercises set video_url='https://www.youtube.com/shorts/Xv2BOjd8V-o' where name='Crossover na polia alta';
update public.exercises set video_url='https://www.youtube.com/shorts/Xv2BOjd8V-o' where name='Crucifixo na polia alta';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino fechado';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino fechado no smith';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino fechado com halteres';
update public.exercises set video_url='https://www.youtube.com/shorts/sAzSNNXt3Rw' where name='Supino declinado com halteres';
update public.exercises set video_url='https://www.youtube.com/shorts/sAzSNNXt3Rw' where name='Supino declinado com halteres pegada neutra';
update public.exercises set video_url='https://www.youtube.com/shorts/sAzSNNXt3Rw' where name='Supino declinado na máquina';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino reto com barra';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino reto com barra pegada fechada';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino reto com barra pegada aberta';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino com pausa de 2 segundos';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino parcial metade inferior';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino parcial metade superior';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino tempo controlado 3-1-3';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino reto com barra 2 tempos metade inferior e completa';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino reto com barra 2 tempos metade superior e completa';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino reto com barra com pausa de 3 segundos';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino reto com barra parcial final';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino reto com barra isometria no ponto de maior tensão';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino reto com barra tempo controlado 4-2-4';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino reto com barra drop-set';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino reto com barra rest-pause';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino reto com barra cluster set';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino reto com barra pirâmide crescente';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino reto com barra pirâmide decrescente';
update public.exercises set video_url='https://www.youtube.com/shorts/VDqB_G6h6ns' where name='Supino reto com barra método 21';
update public.exercises set video_url='https://www.youtube.com/shorts/A-EE-dLkRSs' where name='Remada curvada com barra';
update public.exercises set video_url='https://www.youtube.com/shorts/A-EE-dLkRSs' where name='Remada com pausa de 2 segundos';
update public.exercises set video_url='https://www.youtube.com/shorts/A-EE-dLkRSs' where name='Remada tempo controlado 3-1-3';
update public.exercises set video_url='https://www.youtube.com/shorts/A-EE-dLkRSs' where name='Remada curvada com barra 2 tempos metade inferior e completa';
update public.exercises set video_url='https://www.youtube.com/shorts/A-EE-dLkRSs' where name='Remada curvada com barra 2 tempos metade superior e completa';
update public.exercises set video_url='https://www.youtube.com/shorts/A-EE-dLkRSs' where name='Remada curvada com barra com pausa de 3 segundos';
update public.exercises set video_url='https://www.youtube.com/shorts/A-EE-dLkRSs' where name='Remada curvada com barra parcial final';
update public.exercises set video_url='https://www.youtube.com/shorts/A-EE-dLkRSs' where name='Remada curvada com barra isometria no ponto de maior tensão';
update public.exercises set video_url='https://www.youtube.com/shorts/A-EE-dLkRSs' where name='Remada curvada com barra tempo controlado 4-2-4';
update public.exercises set video_url='https://www.youtube.com/shorts/A-EE-dLkRSs' where name='Remada curvada com barra drop-set';
update public.exercises set video_url='https://www.youtube.com/shorts/A-EE-dLkRSs' where name='Remada curvada com barra rest-pause';
update public.exercises set video_url='https://www.youtube.com/shorts/A-EE-dLkRSs' where name='Remada curvada com barra cluster set';
update public.exercises set video_url='https://www.youtube.com/shorts/A-EE-dLkRSs' where name='Remada curvada com barra pirâmide crescente';
update public.exercises set video_url='https://www.youtube.com/shorts/A-EE-dLkRSs' where name='Remada curvada com barra pirâmide decrescente';
update public.exercises set video_url='https://www.youtube.com/shorts/A-EE-dLkRSs' where name='Remada curvada com barra método 21';
update public.exercises set video_url='https://www.youtube.com/shorts/Esm3Nhe5OPs' where name='Leg press horizontal';
update public.exercises set video_url='https://www.youtube.com/shorts/hFXPxXkYr_o' where name='Clean com barra';
update public.exercises set video_url='https://www.youtube.com/shorts/c5QXoJtlR7o' where name='Rosca alternada com halteres';

-- 2) Completar faltantes conhecidos (so onde esta vazio)
update public.exercises set video_url='https://www.youtube.com/shorts/czo8rlr57uY', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Pronação e supinação com halter' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/xRSqEN9PBLY', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Flexão com elástico' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/reKEKMR36Ns', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Desenvolvimento unilateral com kettlebell' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/pUHmkMAstcI', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Z press com halteres' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/pUHmkMAstcI', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Z press com barra' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/3VLTzIrnb5g', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Desvio radial com halter' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/3VLTzIrnb5g', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Desvio ulnar com halter' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/3VLTzIrnb5g', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Rotação de punho com barra curta' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/vNbatvOweWw', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Pinch grip com anilhas' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/Kh0871u60z0', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Apertar hand grip' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/2WP49wiI2vg', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Extensão de dedos com elástico' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/czo8rlr57uY', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Pronação com barra curta' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/czo8rlr57uY', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Supinação com barra curta' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/MEOt2Wu7Yeo', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Agachamento com salto' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/XTM3PcjCkO8', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Flexora com elástico' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/2K1TdqzfJ0g', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Flexora deslizante com calcanhar' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/eAY0hG1CqFE', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Bom dia com barra' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/4LYL84PV3AY', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Bom dia com halteres' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/2K1TdqzfJ0g', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Bi-set mesa flexora e stiff' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/42YWjOgjJHI', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Good morning no smith' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/XTM3PcjCkO8', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Flexora sentada com elástico' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/oyk9k--1M0o', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Ponte de posterior com bola suíça' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/oyk9k--1M0o', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Flexão de joelho com bola suíça' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/MEOt2Wu7Yeo', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Agachamento com salto com peso' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/EVxSkNpbgZ4', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Box step over' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/zoisCtp--6Q', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Corrida na esteira intervalada' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/VvMvAZKcGDY', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Elíptico intervalado' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/eEsrTM8HcrE', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Escada ergométrica' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/c3godnVVGSo', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Remo ergométrico intervalado' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/zoisCtp--6Q', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Caminhada inclinada com peso' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/eEsrTM8HcrE', instructions_pt=coalesce(nullif(instructions_pt,''),'Video curto de demonstracao (pessoa real ou boneco anatomico), sem personagem de IA falando. Siga o movimento-base do video e aplique a variacao/metodo do nome do exercicio, controlando a volta e respirando: solte o ar no esforco.') where name='Subida de escada com peso' and (video_url is null or video_url='');

-- 3) Seguranca: limpar qualquer video >60s restante (nome divergente no banco) e o indisponivel 8hirMi0MX8E
update public.exercises set video_url=null where video_url like '%nBxDwKPLGrY%'; -- 772s COMO FAZER AGACHAMENTO BÚLGARO: DO INICIANTE AO AVANÇADO
update public.exercises set video_url=null where video_url like '%6U4nuTGfkps%'; -- 692s 30 Dias na Esteira com Inclinação: Resultados Reais e Como Replicar
update public.exercises set video_url=null where video_url like '%ywiIr7GLi7c%'; -- 615s 10 Min Chest Workout at Home (No Equipment) | 3D Guided
update public.exercises set video_url=null where video_url like '%OO9xx7UVUJA%'; -- 605s Leg Press 45 Para Glúteos: Execução Correta (Passo a Passo)
update public.exercises set video_url=null where video_url like '%9-ddTPZ5gok%'; -- 595s COMO FAZER STIFF COM BARRA E HALTERES | EXECUÇÃO CORRETA
update public.exercises set video_url=null where video_url like '%erlUo00Z1gY%'; -- 569s Coach Wil, explica a melhor progressão para dominar o Box Jump
update public.exercises set video_url=null where video_url like '%VdOIgsHlnbs%'; -- 552s PULLDOWN COM BARRA: COMO FAZER E TRABALHAR MELHOR AS COSTAS
update public.exercises set video_url=null where video_url like '%oq1sBnLzPYE%'; -- 505s Braços e peitos firmes e tonificados com apenas 1 exercício | Barras Paralelas
update public.exercises set video_url=null where video_url like '%PjTsMW3G1gY%'; -- 492s Renegade Row: Stop Letting Your Hips Twist
update public.exercises set video_url=null where video_url like '%v50XbvJ4QrE%'; -- 488s 15 BEST Triceps Workouts Routine You Need To Try
update public.exercises set video_url=null where video_url like '%omHXZMFv2BI%'; -- 459s COMO REMAR EN LA MAQUINA DE REMO
update public.exercises set video_url=null where video_url like '%QBM2qG5o4Es%'; -- 409s Big Chest Workout at Home | No Equipment | 3D Guided Workout
update public.exercises set video_url=null where video_url like '%ljgqer1ZpXg%'; -- 381s STOP F*cking Up Face Pulls (PROPER FORM!)
update public.exercises set video_url=null where video_url like '%xs87rtgGddc%'; -- 369s Mountain Climber, From Start to Finish: 3 Papers Compared | Exercise Guide | GYMKC
update public.exercises set video_url=null where video_url like '%7P211KiAUmg%'; -- 368s Battle Ropes for Beginners
update public.exercises set video_url=null where video_url like '%ccrLW4IID4g%'; -- 343s Puxador Articulado Supinado: A Técnica que Vai Mudar Seu Treino!
update public.exercises set video_url=null where video_url like '%t6aIztuCscY%'; -- 305s 3D Anatomy of the Dumbbell Bench Press | Chest &amp; Triceps Activation 💪🔥TricepsWorkout#PectoralisMajor
update public.exercises set video_url=null where video_url like '%Nj55GhYideU%'; -- 251s BEST Exercise Arms  ( Biceps , Triceps , Wrist )
update public.exercises set video_url=null where video_url like '%I1uIWrhkQmI%'; -- 222s APRENDENDO A FAZER BURPEE E POLICHINELO - LEARNING TO MAKE BURPEE AND POLYCHINEL
update public.exercises set video_url=null where video_url like '%UXD_Us-c2_U%'; -- 193s 🔴COMO FAZER O EXERCÍCIO STIFF - TUTORIAL / Saiba o que dá RESULTADO para a parte de trás das pernas
update public.exercises set video_url=null where video_url like '%wMD00GTgpYQ%'; -- 179s The anatomy of the Pistol Squat (Step-by-Step Progression) 3D anatomy
update public.exercises set video_url=null where video_url like '%TrNEnQ5XCBE%'; -- 154s How to Sumo Deadlift Correctly - Avoid Common Mistakes | 3D Anatomical Analysis
update public.exercises set video_url=null where video_url like '%zrcoAxkUFW0%'; -- 146s ABDÔMEN DE AÇO:Esmagando tudo!O abdominal que não pode faltar no seu treino.#shortsfeed#shorts#short
update public.exercises set video_url=null where video_url like '%_O8ttLeav2I%'; -- 144s 6 Best Ab Exercises to Do at Home | Guided 3D Workout
update public.exercises set video_url=null where video_url like '%36_EC-MgVz8%'; -- 140s The Hack Squat Guide: Form, Muscles, and Mistakes to Avoid
update public.exercises set video_url=null where video_url like '%FdzmJiIHIPw%'; -- 119s Incline Hammer Curls
update public.exercises set video_url=null where video_url like '%4qFILD38DHw%'; -- 113s Destroy Belly Fat: 5 Core Moves That Actually Work
update public.exercises set video_url=null where video_url like '%SnHdBY_sK6M%'; -- 112s How to Do a Dumbbell Thruster | Warrior Fitness
update public.exercises set video_url=null where video_url like '%dNz6xpTi-7g%'; -- 110s Treino de trapézio completo: 5 exercícios para as 3 partes
update public.exercises set video_url=null where video_url like '%24X8khQM4qI%'; -- 97s Rosca inversa na Musculação bodybuilding RADDICORE ®
update public.exercises set video_url=null where video_url like '%5PsL9UT6sPk%'; -- 92s Tibialis Anterior Function: Dorsiflex (3D Animation)
update public.exercises set video_url=null where video_url like '%f6Fy-oOTFs0%'; -- 88s Sled Pull
update public.exercises set video_url=null where video_url like '%dHxa57kBAmc%'; -- 87s The Pallof Press: GAME CHANGING DEEP CORE exercise (Must Try!) #backpainrelief #backpain
update public.exercises set video_url=null where video_url like '%is9x__5n50A%'; -- 84s Tríceps francês do jeito certo (o Juca fazia errado)
update public.exercises set video_url=null where video_url like '%imYy1V9NgBQ%'; -- 83s Jump Rope | Anatomical Analysis + Active Muscles
update public.exercises set video_url=null where video_url like '%s8yUXsZrgE0%'; -- 80s BWS Programs - Leg Press Calf Raises
update public.exercises set video_url=null where video_url like '%mtZOrNqFywg%'; -- 77s Crucifixo Invertido na Máquina Pegada Neutra
update public.exercises set video_url=null where video_url like '%bvfjVo8wbeg%'; -- 75s Spinning Bike: Muscle Engagement &amp; Movement Phases
update public.exercises set video_url=null where video_url like '%KhK5HWJfsrQ%'; -- 75s PULLEY TRÍCEPS CORDA - FAÇA ASSIM!
update public.exercises set video_url=null where video_url like '%k-k4DPptHtU%'; -- 72s Shoulder Workout: Front, Lateral &amp; Rear Delt Exercises for Mass
update public.exercises set video_url=null where video_url like '%jfuHAYOEw9I%'; -- 72s Chest Fly Workout: Seated Pec-Deck Machine for Mass &amp; Pump
update public.exercises set video_url=null where video_url like '%OB1zwmUjdRI%'; -- 72s Chest Workout: Decline Dumbbell Fly &amp; Drop Set for Mass
update public.exercises set video_url=null where video_url like '%mdST7qu5UFI%'; -- 72s Leg Workout: 3 Quad Exercises for Mass &amp; Definition
update public.exercises set video_url=null where video_url like '%nO2EivsXxFk%'; -- 72s Dumbbell Jefferson Curl for Spine Mobility &amp; Flexibility
update public.exercises set video_url=null where video_url like '%BDRVdke43hU%'; -- 69s Fast Fit - Flexão de braços fechada
update public.exercises set video_url=null where video_url like '%aoP0s_MjN-g%'; -- 67s Cable Crossover - Chest Exercise - Bodybuilding.com
update public.exercises set video_url=null where video_url like '%Eif1pSbCMLU%'; -- 66s 3 Exercises for Bigger Triceps (3D Form Guide) 💪
update public.exercises set video_url=null where video_url like '%vTXZEwGb3xM%'; -- 66s Decline Dumbbell Bench Press - Chest Exercise
update public.exercises set video_url=null where video_url like '%9_JPTA3ie7k%'; -- 65s Barbell Bench Press - Chest Exercise
update public.exercises set video_url=null where video_url like '%rLap-UlZAr4%'; -- 61s Remada curvada
update public.exercises set video_url=null where video_url like '%l7NMPFRWkKc%'; -- 61s 5 Best Exercises for Bigger Glutes &amp; Strong Hamstrings #strongabs #motivation #delttraining #legday
update public.exercises set video_url=null where video_url like '%hAfulb1q0d4%'; -- 61s The Clean: Gym Shorts (How To)
update public.exercises set video_url=null where video_url like '%8hirMi0MX8E%'; -- Nones indisponivel

-- 4) Conferencia apos rodar: listar restantes sem video (esperado: os 11 nao mapeados localmente)
-- select name, video_url from public.exercises where video_url is null or video_url='' order by name;
-- select count(*) total, count(video_url) com_video, count(*)-count(video_url) sem_video from public.exercises;
