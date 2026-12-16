// The contents of the notification dialogs: the time (time_picker), and a checkbox per day before the event
// for the additional notification (add_day_<n>).
import { AppColors, Space, Type } from '../../theme/Theme';
import { ADDITIONAL_DAYS } from '../../model/SettingsStore';
import { EventFormat } from '../../common/EventFormat';

const DAY_STRINGS: string[] = ['one_day_before', 'two_days_before', 'three_days_before', 'four_days_before',
  'five_days_before', 'six_days_before', 'seven_days_before', 'ten_days_before', 'fourteen_days_before',
  'twentyone_days_before'];

/** "~8:00 AM", as the original writes a time [hour, minute]. */
export function timeText(t: number[]): string {
  const h12 = t[0] % 12 === 0 ? 12 : t[0] % 12;
  const minute = t[1] < 10 ? `0${t[1]}` : `${t[1]}`;
  return `~${h12}:${minute} ${EventFormat.str(t[0] < 12 ? 'settings_time_am' : 'settings_time_pm')}`;
}

/** "One day before", for one of ADDITIONAL_DAYS. */
export function dayName(day: number): string {
  return EventFormat.str(DAY_STRINGS[ADDITIONAL_DAYS.indexOf(day)]);
}

@ComponentV2
export struct DaysChoice {
  /** The days chosen now. */
  @Param chosen: number[] = [];
  /** The name of each of ADDITIONAL_DAYS, in its order. */
  @Param names: string[] = [];
  @Event onSet: (day: number, on: boolean) => void = () => {
  };

  build() {
    Column() {
      ForEach(ADDITIONAL_DAYS, (day: number, i: number) => {
        Row({ space: Space.m }) {
          Checkbox({ name: `day_${day}` })
            .id(`add_day_${day}`)
            .select(this.chosen.indexOf(day) >= 0)
            .selectedColor(AppColors.brand)
            .onChange((value: boolean) => {
              this.onSet(day, value);
            })
          Text(this.names[i] ?? '')
            .fontSize(Type.body)
            .fontColor(AppColors.textPrimary)
            .layoutWeight(1)
        }
        .width('100%')
        .height(40)
        .onClick(() => {
          this.onSet(day, this.chosen.indexOf(day) < 0);
        })
      }, (day: number) => `${day}_${this.chosen.indexOf(day) >= 0}`)
    }
    .width('100%')
  }
}

@ComponentV2
export struct TimeChoice {
  @Param selected: Date = new Date(2000, 0, 1, 8, 0);
  @Event onPick: (hour: number, minute: number) => void = () => {
  };

  build() {
    TimePicker({ selected: this.selected })
      .id('time_picker')
      .onChange((value: TimePickerResult) => {
        this.onPick(value.hour, value.minute);
      })
  }
}
