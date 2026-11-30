import{g as z,b as q,a as P,as as X,s as I,X as F,_ as U,q as Y,Z as K,Y as Q,W,a1 as Z,at as H}from"./common.nw4sbtvaqe.js";import{d as J,r as n,g as N,z as R,o as b,c as V,a as o,p as i,s as f,Q as ee,m as ae,t as g,j as S,F as L}from"./vendor.nw4sbtvaqe.js";const se=()=>z({query:`
      {
        processes(
          first: 100
          active: true
        ) {
          data {
            id
            name
            stages {
              id
              type
              name
              startAt
              endAt
              status
            }
            schoolYear {
              year
            }
            grades {
              id
              name
            }
          }
        }
      }
    `}).then(h=>h.data.data.processes.data.filter(r=>r.stages.length)),te=w=>z({variables:w,query:`
      query vacancies(
        $processes: [ID!]
      ) {
        vacancies(
          processes: $processes
        ) {
          process
          grade
          school
          period
        }
        schools(
          first: 200
          processes: $processes
        ) {
          data {
            id
            name
            lat: latitude
            lng: longitude
            area_code
            phone
            email
            address
          }
        }
      }
    `}).then(r=>({vacancies:r.data.data.vacancies,schools:r.data.data.schools.data.map(u=>({...u,position:{lat:u.lat,lng:u.lng}}))})),oe={class:"pmd-consultar-escola"},le={class:"row"},ne={class:"col-12"},ie={class:"mt-2"},re={class:"d-flex justify-content-between"},de={class:"d-flex align-items-center mt-3"},ce={class:"row"},ue={class:"col-12 mt-4"},me={class:"card"},pe={class:"pmd-school-popup"},ve={class:"fw-semibold"},_e=J({__name:"SchoolFind",setup(w){const{loader:h,data:r}=q([]),{loader:u}=q(),$=n([]),k=n([]),d=P(),B=N(()=>d.map.config),m=n(d.map.center.lat),p=n(d.map.center.lng),E=n(d.map.zoom),M=n(!1),_=n(null),y=n(Z()),x=n(),C=n(),D=N(()=>{const a=[],e=[];return r.value.forEach(s=>{s.grades.forEach(t=>{e.indexOf(t.id)===-1&&(e.push(t.id),a.push({key:t.id,label:t.name}))})}),a.sort((s,t)=>s.label>t.label?1:-1)}),A=N(()=>k.value.filter(a=>a.id).filter(a=>{const e=$.value.filter(s=>Number(s.school)===Number(a.id));return x.value?e.find(s=>Number(s.grade)===Number(x.value)):!0}).filter(a=>a.lat&&a.lng).map(a=>({...a,title:a.name,position:new H(Number(a.lat),Number(a.lng))}))),T=a=>{var t,l;const e=String((t=a.area_code)!=null?t:"").trim(),s=String((l=a.phone)!=null?l:"").trim();return e&&s?`(${e}) ${s}`:s||"Telefone n\xE3o informado"},j=()=>{const a=A.value.map(l=>l.position).filter(Boolean);if(!a.length)return;const e=a.map(l=>l.lat()),s=a.map(l=>l.lng());m.value=(Math.min(...e)+Math.max(...e))/2,p.value=(Math.min(...s)+Math.max(...s))/2;const t=Math.max(Math.max(...e)-Math.min(...e),Math.max(...s)-Math.min(...s));E.value=t>.08?12:t>.03?13:14};(()=>{h(()=>se()).then(a=>{u(()=>te({processes:a.map(e=>e.id)})).then(e=>{$.value=e.vacancies,k.value=e.schools,j()})})})();const G=()=>{var t,l,v;if(!_.value)return;const a=d.entity.city||((t=window.config)==null?void 0:t.city)||"Laguna",e=d.entity.state||((l=window.config)==null?void 0:l.state)||"SC",s=[_.value,a,e].filter(c=>c).join(", ");M.value=!0,(v=C.value)==null||v.geocode({address:s},(c,O)=>{O==="OK"&&c&&(m.value=c[0].geometry.location.lat(),p.value=c[0].geometry.location.lng(),y.value.position=c[0].geometry.location,E.value=15)}).finally(()=>{M.value=!1})};return R(()=>{var a,e,s,t,l,v;C.value=new X,(!m.value||!p.value)&&(m.value=Number((s=(e=(a=window.config)==null?void 0:a.map)==null?void 0:e.lat)!=null?s:-28.4829),p.value=Number((v=(l=(t=window.config)==null?void 0:t.map)==null?void 0:l.lng)!=null?v:-48.7811))}),(a,e)=>(b(),V("div",oe,[o("div",le,[o("div",ne,[e[2]||(e[2]=o("h2",{class:"title-find-school"},"Consultar escola",-1)),i(Y,{flat:"",class:"bg-primary mt-4"},{default:f(()=>[i(I,null,{default:f(()=>[o("form",{onSubmit:ee(G,["prevent"])},[i(F,{modelValue:_.value,"onUpdate:modelValue":e[0]||(e[0]=s=>_.value=s),label:"Endere\xE7o","label-class":"form-label-bg-blue",name:"address",type:"TEXT",placeholder:"Digite o seu endere\xE7o (rua e n\xFAmero)","container-class":"w-100"},null,8,["modelValue"]),o("div",ie,[o("div",re,[i(F,{id:"grade",modelValue:x.value,"onUpdate:modelValue":e[1]||(e[1]=s=>x.value=s),label:"S\xE9rie","label-class":"form-label-bg-blue",name:"grade",type:"SELECT",options:D.value,placeholder:"Selecione a s\xE9rie","container-class":"mr-3 w-100",searchable:""},null,8,["modelValue","options"]),o("div",de,[i(U,{"data-test":"btn-search-school",loading:M.value,type:"submit",icon:"fa-search",class:"w-100 bg-primary-light text-primary flex-row",style:{height:"45px"},"loading-normal":""},null,8,["loading"])])])])],32)]),_:1})]),_:1})])]),o("div",ce,[o("div",ue,[o("div",me,[i(W,{config:B.value,lat:m.value,lng:p.value,zoom:E.value,style:{height:"400px"}},{default:f(({map:s})=>[y.value.position?(b(),ae(K,{key:0,map:s,marker:y.value},{default:f(()=>[o("strong",null,g(y.value.title),1)]),_:2},1032,["map","marker"])):S("",!0),i(Q,{markers:A.value,map:s},{default:f(({marker:t})=>[o("div",pe,[e[5]||(e[5]=o("div",{class:"small text-uppercase text-muted"},"Escola",-1)),o("div",ve,g(t.name),1),t.address?(b(),V(L,{key:0},[e[3]||(e[3]=o("div",{class:"small text-uppercase text-muted mt-2"},"Endere\xE7o",-1)),o("div",null,g(t.address),1)],64)):S("",!0),e[6]||(e[6]=o("div",{class:"small text-uppercase text-muted mt-2"},"Telefone",-1)),o("div",null,g(T(t)),1),t.email?(b(),V(L,{key:1},[e[4]||(e[4]=o("div",{class:"small text-uppercase text-muted mt-2"},"E-mail",-1)),o("div",null,g(t.email),1)],64)):S("",!0),e[7]||(e[7]=o("div",{class:"small text-muted mt-2"}," Laguna / SC ",-1))])]),_:2},1032,["markers","map"])]),_:1},8,["config","lat","lng","zoom"])])])])]))}});export{_e as default};
