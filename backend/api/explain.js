import { explain, MODEL } from '../lib/ai.js';
import { makeHandler } from '../lib/handler.js';
import * as sources from '../lib/sources.js';
import { store, verify } from '../lib/store.js';

export default makeHandler({ verify, store, sources, explain, model: MODEL });
