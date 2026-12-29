// Lecture du texte d'une photo dans le navigateur (Tesseract, français).
// Le programme et son dictionnaire sont téléchargés au premier usage ; la photo,
// elle, reste sur l'appareil.
let chargement;

function chargerTesseract() {
  chargement ??= new Promise((ok, echec) => {
    const s = document.createElement('script');
    s.src = 'https://cdn.jsdelivr.net/npm/tesseract.js@5.1.1/dist/tesseract.min.js';
    s.integrity = 'sha384-GJqSu7vueQ9qN0E9yLPb3Wtpd7OrgK8KmYzC8T1IysG1bcvxvIO4qtYR/D3A991F';
    s.crossOrigin = 'anonymous';
    s.onload = ok;
    s.onerror = () => { chargement = undefined; echec(new Error('Tesseract non chargé')); };
    document.head.appendChild(s);
  });
  return chargement;
}

window.lireTextePhoto = async (octets) => {
  await chargerTesseract();
  const lecteur = await Tesseract.createWorker('fra');
  try {
    const { data } = await lecteur.recognize(new Blob([octets]));
    return data.text;
  } finally {
    await lecteur.terminate();
  }
};
