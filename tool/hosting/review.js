// Included inside the pinned legacy app. Only the original save path writes.
function reviewExercise(timer, stoppedAt, finish) {
  if (!timer.w || !timer.d || timer.reviewOpen || timer.as == null) return;
  const elapsed = stoppedAt - timer.d.a;
  if (elapsed < 1000) return;
  if (elapsed < 4 * 60 * 60 * 1000) return finish(stoppedAt, false);

  const session = timer.as;
  const start = timer.d.a;
  const minutes = Math.floor(elapsed / 60000);
  const max = Math.min(1439, minutes);
  const dialog = document.createElement('dialog');
  dialog.id = 'exercise-review';
  dialog.lang = 'ko';
  dialog.setAttribute('aria-labelledby', 'exercise-title');
  dialog.innerHTML = `
    <style>
      #exercise-review {border:none;border-radius:20px;background:white;color:#202124;
        padding:24px;box-sizing:border-box;width:min(360px,calc(100vw - 36px));
        font:16px/1.5 Pretendard,-apple-system,BlinkMacSystemFont,sans-serif;}
      #exercise-review::backdrop {background:rgba(0,0,0,.38)}
      #exercise-review h2 {font-size:20px;margin:0 0 10px;font-weight:700}
      #exercise-review p {font-size:15px;color:#555;margin:0 0 18px;word-break:keep-all}
      #exercise-review label {display:flex;align-items:center;gap:10px;border:1px solid #608ef9;
        border-radius:14px;padding:10px 14px}
      #exercise-review input {min-width:0;flex:1;border:0;font:inherit;outline:none;background:white;color:#222}
      #exercise-review footer {display:flex;justify-content:flex-end;gap:10px;margin-top:22px}
      #exercise-review button {font:inherit;font-weight:600;color:#608ef9;border:0;
        background:#fff;padding:9px 16px;border-radius:22px;cursor:pointer}
      #exercise-review button[type=submit] {background:#608ef9;color:white;min-width:80px}
      #exercise-review button:disabled {background:#dbdde2;cursor:default}
    </style>
    <form>
      <h2 id="exercise-title">운동 시간을 확인해 주세요</h2>
      <p>타이머가 ${Math.floor(minutes / 60)}시간 ${minutes % 60}분 동안 켜져 있었어요. 실제로 운동한 시간만 입력해 주세요.</p>
      <label><input required maxlength="4" inputmode="numeric" aria-label="실제 운동 시간" placeholder="1~${max}" autofocus>분</label>
      <footer><button type="button">계속 운동</button><button type="submit" disabled>저장</button></footer>
    </form>`;
  const input = dialog.querySelector('input');
  const save = dialog.querySelector('[type=submit]');
  const valid = () => /^\d+$/.test(input.value) && +input.value > 0 && +input.value <= max;
  input.oninput = () => { save.disabled = !valid(); };
  dialog.querySelector('[type=button]').onclick = () => dialog.close();
  dialog.onclose = () => { timer.reviewOpen = false; dialog.remove(); };
  dialog.querySelector('form').onsubmit = event => {
    event.preventDefault();
    if (save.disabled || !valid()) return;
    save.disabled = true;
    dialog.close();
    if (timer.c != null && timer.w && timer.as === session && timer.d.a === start) {
      finish(start + Number(input.value) * 60000, true);
    }
  };
  document.body.appendChild(dialog);
  dialog.showModal();
  timer.reviewOpen = true;
}
