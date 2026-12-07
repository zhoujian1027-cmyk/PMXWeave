import { isAnalysisType } from './analysis_profiles.mjs';
import fs from 'node:fs';
import path from 'node:path';
import {resolveSidecar} from './regression_layout.mjs';
export function fitNarrativePolicy(dir,family) {
  const isFit=isAnalysisType(family,'nlme');
  const fields={};let key='';
  const file=path.join(dir,'report_metadata.dcf');
  if(isFit && fs.existsSync(file)) for(const line of fs.readFileSync(file,'utf8').split(/\r?\n/)) {
    const m=line.match(/^([^\s:]+):\s*(.*)$/);
    if(m){key=m[1];fields[key]=m[2];}
    else if(/^\s+\S/.test(line) && key) fields[key]+=' '+line.trim();
    else if(!line.trim()) key='';
  }
  const mode=(fields.Narrative??'required').trim().toLowerCase(),reason=(fields.NarrativeReason??'').trim();
  if(!['required','omit'].includes(mode)) throw new Error('Narrative must be required or omit');
  if(mode==='omit' && !reason) throw new Error('Narrative omission requires the explicit user request in NarrativeReason');
  let targets=[];
  if(family==='er') {
    const context=resolveSidecar(dir,'report_context.json');
    const result=fs.existsSync(context)?JSON.parse(fs.readFileSync(context,'utf8')).result:null;
    targets=Object.keys(result?.section_results??{}).filter(title=>
      /Graphical analyses for | regression for |^4\.3\.\d+\s/.test(title));
  }
  if(isFit) {
    const e=resolveSidecar(dir,'report_evidence.json');
    const evidence=fs.existsSync(e)?JSON.parse(fs.readFileSync(e,'utf8')):{};
    targets=evidence.narrative?.required_result_targets??[
      '5.1 Data','5.2 Base model','5.3 Covariate selection','5.4 Final model','5.5 Model evaluation'];
  }
  return {required:mode!=='omit',reason,required_result_targets:targets};
}
export function checkFitNarrative(draft,policy) {
  if(!policy.required) return;
  for(const section of ['Discussion','Conclusion']) {
    const value=draft.sections?.[section];
    if(!(typeof value==='string'?value.trim():Array.isArray(value) && value.length))
      throw new Error('NARRATIVE_REQUIRED: missing '+section);
  }
  const missing=policy.required_result_targets.filter(t=>!Object.hasOwn(draft.section_results??{},t));
  if(missing.length) throw new Error('NARRATIVE_REQUIRED_RESULTS: '+missing.join('; '));
}

export const reportContentPolicy = 1;
export const reportContentGuidance = [
  'Keep study numbers in the tables and figures. In prose, interpret the findings and cite their evidence. Do not list estimates, intervals, counts, percentages, axis ranges or values already displayed.',
  'An essential number needs a citation and a specific scientific reason. In the draft, use numeric_discussion keyed by the exact section title and 1-based paragraph number, for example {"Discussion":{"1":"The upper bound determines whether the prespecified threshold was excluded."}}. Reasons are saved in the narrative record and are not printed. Avoid repeating the same finding elsewhere.',
  'Put model equations, fitting and comparison procedures, thresholds, covariate coding and reference choices in sections.Methods or sections.CovariateAnalysis. Results explain retained effects, fit behavior, precision and what the evidence supports.',
];

const methodSections = new Set([
  'Objectives','ExposureMeasures','DataAssembly','DataHandling','Methods','CovariateAnalysis',
  'Software','References','DataSources','DatasetCreation','ConcentrationUnits','ECGEndpoint',
  'MissingData','MissingPK','MissingQTc'
]);
const resultSections = new Set(['DataDescription','DataExploration','BaseModel','FullModel','Diagnostics','Simulations']);
const procedure = /\b(?:covariates? (?:were|was) (?:screened|tested|evaluated|compared) (?:by|using|as|on|with)|(?:was|were) (?:tested|screened|entered|coded|modelled|modeled) as (?:a |an )?(?:power|linear|additive|categorical|continuous|exponential|log[- ]normal)|(?:was|were) (?:centred|centered) (?:on|at)|(?:forward (?:inclusion|selection)|backward (?:deletion|elimination)) (?:was|were) (?:used|performed)|(?:the )?(?:analysis|estimation|screening) (?:followed|used) (?:the )?(?:stepwise|concentration[- ]first|pk[- ]first|focei|maximum likelihood)|(?:was|were) (?:fitted|estimated) (?:by|using) (?:focei|first[- ]order conditional|maximum likelihood|restricted maximum likelihood)|(?:model|covariate) (?:selection|retention) (?:required|used) (?:an? )?(?:RSE|BIC|p[- ]value|significance)|(?:as|with) (?:the )?(?:categorical|fitted|reference) (?:level|group))\b/i;

function resultNumbers(text) {
  return text.replace(/\{\{(?:table|figure):[^{}]+\}\}/gi,'')
    .replace(/\b(?:tables?|figures?|sections?|appendix)\s+[A-Z]?\d+(?:\.\d+)*(?:\s*(?:[-–—]|to)\s*\d+(?:\.\d+)*)?/gi,'')
    .replace(/\b(?:grade|phase|study|cohort|visit|day|week|cycle|group|category)\s+\d+[A-Z]?\b/gi,'')
    .replace(/\b\d+\s*[-–]?\s*(?:compartment(?:al)?|sided|order)(?:s)?\b/gi,'')
    .replace(/\b(?:90|95|99)\s*%\s*(?:CI|confidence|prediction|credible)\b/gi,'')
    .match(/(?<![A-Za-z0-9_])(?:\d{1,3}(?:,\d{3})+|\d+(?:\.\d+)?|\.\d+)(?:e[+-]?\d+)?(?![A-Za-z0-9_])/gi)??[];
}

export function checkNarrativeContent(draft) {
  const checked = [
    ...Object.entries(draft.sections??{}).filter(([section])=>!methodSections.has(section)),
    ...Object.entries(draft.section_results??{}),
  ];
  for(const [section,value] of checked) {
    const paragraphs=Array.isArray(value)?value:[value];
    for(const [index,paragraph] of paragraphs.entries()) {
      if(typeof paragraph!=='string') continue;
      const where=section+' paragraph '+(index+1);
      if((resultSections.has(section) || Object.hasOwn(draft.section_results??{},section)) && procedure.test(paragraph))
        throw new Error('NARRATIVE_METHOD_IN_RESULTS: '+where+'. Put study procedures in Methods and keep the finding here.');
      const numbers=resultNumbers(paragraph);
      if(!numbers.length) continue;
      const reason=draft.numeric_discussion?.[section]?.[index+1];
      if(typeof reason!=='string' || reason.trim().split(/\s+/).length<5 ||
         !/\{\{(?:table|figure):[^{}]+\}\}|\b(?:table|figure)\s+\d+\b/i.test(paragraph))
        throw new Error('NARRATIVE_NUMBER_REPEATED: '+where+' ('+numbers.join(', ')+'). Interpret the cited table or figure without quoting its numbers, or add a specific reason in numeric_discussion and cite the source.');
    }
  }
}
