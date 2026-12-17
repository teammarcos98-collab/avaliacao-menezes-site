-- Últimos 6 exercícios sem vídeo — Shorts <=60s, duração verificada em 17/12/2026
-- Agachamento com elástico: 24s | Bi-set abdominal supra e infra: 38s (movimento-base infra/supra)
-- Bi-set hip thrust e abdução: 27s | Remada com pausa de 2 segundos: 18s (movimento-base remada)
-- Rosca drop-set com halteres: 33s | Tri-set glúteos hip thrust coice e abdução: 13s
update public.exercises set video_url='https://www.youtube.com/shorts/5T88DnXR0d8' where name='Agachamento com elástico' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/qh01mm8e-98' where name='Bi-set abdominal supra e infra' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/HRkrxRGoelA' where name='Bi-set hip thrust e abdução' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/pekCQNIquyQ' where name='Remada com pausa de 2 segundos' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/44YP0wmUrsI' where name='Rosca drop-set com halteres' and (video_url is null or video_url='');
update public.exercises set video_url='https://www.youtube.com/shorts/GG9wunSep_o' where name='Tri-set glúteos hip thrust coice e abdução' and (video_url is null or video_url='');
select count(*) as exercicios, count(video_url) filter (where video_url is not null and video_url<>'') as com_video, count(*) filter (where video_url is null or video_url='') as sem_video from public.exercises;
