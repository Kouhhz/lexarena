/* Lexito se dibuja en un espacio fijo para que los accesorios mantengan su posición. */
function drawLexito(state, level) {
 const eq=state.eq||[], vip=state.prem&&state.pet==="vip", judge=state.pet==="juez";
 const glasses=eq.includes("gafas"), tie=eq.includes("corbata"), toga=eq.includes("toga");
 const sparkles=eq.includes("fx")?'<g fill="#facc55"><path d="m15 49 3 7 7 3-7 3-3 7-3-7-7-3 7-3z"/><path d="m161 28 2 5 5 2-5 2-2 5-2-5-5-2 5-2z"/><circle cx="163" cy="98" r="3"/></g>':"";
 return `<svg viewBox="0 0 180 180" width="180" height="180" aria-hidden="true" xmlns="http://www.w3.org/2000/svg">
 <ellipse cx="90" cy="166" rx="51" ry="7" fill="#020617" opacity=".45"/>
 <g stroke="#51351e" stroke-width="2.5" stroke-linejoin="round">
 <path d="M53 140q-16 12-4 17l19-2 6-12M127 140q16 12 4 17l-19-2-6-12" fill="#e8a83d"/>
 <path d="M45 84q-22 19-17 49 13 10 30-9M135 84q22 19 17 49-13 10-30-9" fill="#87552d"/>
 <path d="M44 99q0-37 46-42 46 5 46 42 0 53-46 55-46-2-46-55" fill="#a96b35"/>
 <path d="M58 104q32-24 64 0l-7 32q-25 22-50 0z" fill="#e8bf79"/>
 ${toga||vip||judge||level===4?`<path d="M45 111l22-10 23 15 23-15 22 10-10 31q-35 22-70 0z" fill="${toga?"#b88a37":"#374151"}"/><path d="m67 103 23 13-12 13zM113 103l-23 13 12 13z" fill="#e5c57f"/>`:""}
 <path d="M39 54 35 24 58 38Q90 21 122 38l23-14-4 30q12 15 5 34-11 25-56 26-45-1-56-26-7-19 5-34" fill="#a96b35"/>
 <path d="M42 56q14-17 34-11 10 4 14 17 4-13 14-17 20-6 34 11 12 23-5 37-17 13-39-7l-4-5-4 5q-22 20-39 7-17-14-5-37" fill="#f1d49a"/>
 <g fill="#fff3d1"><circle cx="65" cy="68" r="18"/><circle cx="115" cy="68" r="18"/></g>
 <g fill="#24201c"><circle cx="65" cy="69" r="10"/><circle cx="115" cy="69" r="10"/></g>
 <g fill="white" stroke="none"><circle cx="62" cy="65" r="3"/><circle cx="112" cy="65" r="3"/></g>
 <path d="m83 82 7-5 7 5-7 12z" fill="#e6a235"/>
 ${tie||vip?`<path d="m83 109 7-3 7 3-3 7 4 19-8 7-8-7 4-19z" fill="#c62838" stroke="#7f1d2d"/><path d="m86 116 8 0" stroke="#f48b87"/>`:""}
 ${glasses?`<g fill="#172033" stroke="#0b1020" stroke-width="3"><rect x="44" y="57" width="38" height="23" rx="8"/><rect x="98" y="57" width="38" height="23" rx="8"/><path d="M82 64q8-5 16 0M44 62l-6-4m98 4 6-4" fill="none"/></g><path d="m51 62 12 0m42 0 12 0" stroke="#93a4bd" stroke-width="2"/>`:""}
 ${vip?`<path d="M58 35 64 8h52l6 27z" fill="#302a27"/><path d="M54 34h72v8H54z" fill="#d7af58"/><circle cx="115" cy="69" r="15" fill="none" stroke="#e6bc61" stroke-width="3"/>`:""}
 ${judge?`<g transform="translate(13 113) rotate(-25)"><rect x="8" y="8" width="6" height="29" rx="2" fill="#885028"/><rect x="0" y="0" width="23" height="12" rx="3" fill="#c48b45"/></g>`:""}
 </g>${sparkles}</svg>`;
}
function cosmeticIcon(id) {
 const art={
  gafas:'<g fill="#263449" stroke="#94a3b8" stroke-width="2"><rect x="3" y="10" width="12" height="9" rx="3"/><rect x="21" y="10" width="12" height="9" rx="3"/><path d="M15 13q3-3 6 0" fill="none"/></g>',
  corbata:'<path d="m12 3 6-2 6 2-3 7 4 17-7 7-7-7 4-17z" fill="#dc3545" stroke="#ff9aa5" stroke-width="1.5"/>',
  toga:'<path d="m5 10 9-6 4 5 4-5 9 6-4 22H9z" fill="#b88a37" stroke="#f5d68b" stroke-width="2"/><path d="m14 5 4 11 4-11" fill="none" stroke="#f5d68b"/>',
  fx:'<path d="m18 2 4 11 12 5-12 4-4 12-4-12L2 18l12-5z" fill="#fbbf24"/>',
  juez:'<path d="M5 12 4 3l8 5q6-4 12 0l8-5-1 9q5 20-13 21Q0 32 5 12" fill="#a96b35"/><circle cx="12" cy="16" r="5" fill="#f1d49a"/><circle cx="24" cy="16" r="5" fill="#f1d49a"/><circle cx="12" cy="16" r="2.5"/><circle cx="24" cy="16" r="2.5"/>'
 };
 return art[id]?`<svg viewBox="0 0 36 36" width="36" height="36" aria-hidden="true">${art[id]}</svg>`:"";
}
