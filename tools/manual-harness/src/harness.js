const detail = document.querySelector("#node-detail");
const buttons = Array.from(document.querySelectorAll(".node"));
function selectNode(index) {
  const node = nodes[index];
  buttons.forEach((button) => button.classList.toggle("selected", button.dataset.index == index));
  detail.innerHTML = `
    <dl>
      <dt>id</dt><dd>${node.id}</dd>
      <dt>kind</dt><dd>${node.kind}</dd>
      <dt>source range</dt><dd>${node.byte_start}..${node.byte_end}</dd>
      <dt>line-column</dt><dd>${node.start_line}:${node.start_column}..${node.end_line}:${node.end_column}</dd>
      <dt>fingerprint</dt><dd>${node.fingerprint}</dd>
    </dl>
    <h3>raw snippet</h3>
    <pre>${escapeHtml(node.raw)}</pre>
  `;
}
function escapeHtml(value) {
  return value.replace(/[&<>"']/g, (char) => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", "\"": "&quot;", "'": "&#39;"
  }[char]));
}
buttons.forEach((button) => button.addEventListener("click", () => selectNode(button.dataset.index)));
selectNode(0);
