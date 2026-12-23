// 「세」의 장소 목록. 이름 → 만드는 함수
import { props, propSheet } from './sheet.js';
import { villa } from './villa.js';
import { room302, room401, room402, room403 } from './units.js';
import { store, laundry } from './shops.js';
import { alley } from './alley.js';
export const PLACES = { props, sheet: propSheet, villa, room402, room401, room403, room302, store, laundry, alley_night: () => alley('night'), alley_day: () => alley('day'), alley_morning: () => alley('morning') };
