// Editor helpers. The pages work without this file.
const STOPS = [7, 11, 15, 19, 23, 27, 31, 35]

for (const area of document.querySelectorAll('textarea.code')) {
  const gutter = document.createElement('pre')
  gutter.className = 'gutter'
  gutter.setAttribute('aria-hidden', 'true')
  area.before(gutter)

  const number = () => {
    const lines = area.value.split('\n').length
    gutter.textContent = Array.from({ length: lines }, (_, i) => i + 1).join('\n')
    gutter.style.height = area.offsetHeight + 'px'
    gutter.scrollTop = area.scrollTop
  }
  area.addEventListener('input', number)
  area.addEventListener('scroll', () => { gutter.scrollTop = area.scrollTop })
  new ResizeObserver(number).observe(area)

  let escaped = false
  area.addEventListener('keydown', (event) => {
    if (event.key === 'Escape') { escaped = true; return }
    if (event.key === 'Enter' && (event.ctrlKey || event.metaKey)) {
      event.preventDefault()
      area.form.requestSubmit(area.form.querySelector('button[value="run"]'))
    } else if (event.key === 'Tab' && !event.shiftKey && !escaped) {
      // Tabs break fixed format COBOL: insert spaces up to the next stop. Esc then Tab leaves the editor.
      event.preventDefault()
      const column = area.selectionStart - area.value.lastIndexOf('\n', area.selectionStart - 1) - 1
      const next = STOPS.find((stop) => stop > column) ?? column + 4
      document.execCommand('insertText', false, ' '.repeat(next - column))
    }
    escaped = false
  })
  number()
}
