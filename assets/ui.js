'use strict'
const get = s => document.querySelector(s)
const all = s => Array.from(document.querySelectorAll(s))
const menu = all('.picker')
document.addEventListener('click',e=>{
  for(const picker of menu) {
    if (!picker.contains(e.target) || e.target.closest('a')) picker.open=false
  }
})
document.addEventListener('keydown',e=>{
  if (e.key==='Escape') for (const picker of menu) if(picker.open) {
    picker.open=false
    picker.querySelector('summary').focus()
  }
})
for (const link of all('.languages a')) {
  link.addEventListener('click',()=>{
    link.hash = location.hash
  })
}
const demo = get('#demo')
const steps = all('.step')
const viewer = get('.viewer')
const imageBox = get('.dialog-image')
let active = 0
function show(n) {
  active = (n+steps.length) % steps.length
  const step = steps[active]
  imageBox.classList.remove('zoomed')
  get('#demo-title').textContent = step.querySelector('h3').textContent
  get('.dialog-bottom p').textContent = step.querySelector('p').textContent
  get('.dialog-bottom span').textContent = `${active+1} / ${steps.length}`
  get('.dialog-image img').src = step.href
  get('.dialog-image img').alt = step.dataset.alt
}
const plainClick = e => !e.metaKey && !e.ctrlKey && !e.shiftKey && !e.altKey && e.button===0
steps.forEach((step,i)=>step.addEventListener('click',e=>{
  if (!plainClick(e)) return
  e.preventDefault()
  steps.forEach(a=>a.removeAttribute('aria-current'))
  step.setAttribute('aria-current','step')
  viewer.dataset.demo = i
  viewer.href = step.href
  viewer.querySelector('img').src = step.href
  viewer.querySelector('img').alt = step.dataset.alt
}))
for (const link of all('[data-demo]')) link.addEventListener('click',e=>{
  if(!demo.showModal || !plainClick(e)) return
  e.preventDefault()
  show(Number(link.dataset.demo))
  demo.showModal()
})
get('.dialog-image img').addEventListener('click',e=>{
  const x=e.offsetX/e.target.clientWidth, y=e.offsetY/e.target.clientHeight
  if(imageBox.classList.toggle('zoomed')){
    imageBox.scrollLeft = x*e.target.clientWidth - imageBox.clientWidth/2
    imageBox.scrollTop = y*e.target.clientHeight - imageBox.clientHeight/2
  }
})
for (const modal of all('dialog')) {
  modal.querySelector('.close').onclick = ()=>modal.close()
  modal.addEventListener('click',e=>{
    const rect=modal.getBoundingClientRect()
    if(e.target===modal && (e.clientX<rect.left || e.clientX>rect.right || e.clientY<rect.top || e.clientY>rect.bottom)) modal.close()
  })
}
get('.prev').onclick = ()=>show(active-1)
get('.next').onclick = ()=>show(active+1)
demo.addEventListener('keydown',e=>{
  if (imageBox.classList.contains('zoomed')) return
  if(e.key==='ArrowLeft') show(active-1)
  if(e.key==='ArrowRight') show(active+1)
})
const movie=get('#movie')
if(movie?.showModal) {
  const video=movie.querySelector('video')
  const heading=movie.querySelector('strong')
  const original=heading.textContent
  for (const link of all('[data-play]')) link.addEventListener('click',e=>{
    if(!plainClick(e)) return
    e.preventDefault()
    heading.textContent=link.dataset.heading||original
    if(video.src!==link.href) video.src=link.href
    video.currentTime=0
    movie.showModal()
    video.play().catch(()=>video.focus())
  })
  movie.addEventListener('close',()=>video.pause())
}

const matchBox=get('.match')
function updateGuide(){
  const key = get('#os').selectedIndex*4+get('#kind').selectedIndex
  all('.match [role="status"]>div').forEach((div,i)=>{div.hidden = i!==key})
}
matchBox.addEventListener('change',updateGuide)
window.addEventListener('pageshow',updateGuide)
updateGuide()
matchBox.hidden=false

const copyCommand=get('.brew-command button')
if(copyCommand && navigator.clipboard?.writeText) {
  const label=copyCommand.textContent
  let reset
  copyCommand.hidden=false
  copyCommand.addEventListener('click',async()=>{
    const code=get('.brew-command code')
    try {
      await navigator.clipboard.writeText(code.textContent)
      copyCommand.textContent=copyCommand.dataset.done
    } catch {
      window.getSelection()?.selectAllChildren(code)
      copyCommand.textContent=copyCommand.dataset.fallback
    }
    clearTimeout(reset)
    reset=setTimeout(()=>copyCommand.textContent=label,3000)
  })
}
