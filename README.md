# Contragolpe

App de iPhone (iOS 26 o posterior). Cuando vas a abrir una red social, sale antes una lección de un minuto. Al acabar decides si entras.

- Lecciones con su fuente. El texto está en `Contenido/lecciones.txt`; `python3 Herramientas/montar.py` lo comprueba y genera el JSON de la app.
- Repaso espaciado: lo que aciertas vuelve a los 1, 3, 7, 21 y 60 días. Lo que fallas, mañana.
- Tiene final: cinco lecciones al día y se acaba.
- Sin cuenta, sin anuncios, sin conexión. La acción de Atajos «Dar un contragolpe», en una automatización «Cuando se abra…», la pone en marcha. No usa la API de Tiempo de Uso.
