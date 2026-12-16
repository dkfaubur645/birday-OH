// Screen "Experimental": The original's experimental settings, reached from Settings > Troubleshoot and extra > Experimental. On top, the disclaimer (a warning icon and 'The following features are experimental…'), the app version ('v1.0.0 (1)') and the buttons 'Check GitHub' and 'Translate the app'. Then three sections that fold as on Settings, one open at a time: App behavior (Days lived milestones, Unbirthdays, Alphabetical order, Full names from contacts: switches with the description of their state), Import and Export (Replace on conflict switch; Import from CSV, Export to CSV, Import from JSON, Export to JSON rows) and Troubleshoot and extra (Delete all events, which asks 'Are you sure?' first). The bottom navigation stays, Settings selected.
// Keep the root id 'page_Experimental', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. A floating button and the kit's
// overlay parts (ConfirmDialog, ContentDialog, BottomSheet, NavDrawer) go last in the Stack.
// Push other screens with this.pathStack.pushPathByName(<name>, <string param>).
// The original has no title bar on Experimental: the AppBar is left out, as on Settings, and the bottom navigation
// stays with Settings selected (Back, and Settings, pop). The three sections fold, one open, all closed on opening.
import type { common, Want } from '@kit.AbilityKit';
import { bundleManager } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors } from '../theme/Theme';
import { ConfirmDialog, Icons, Snackbar } from '../kit/Kit';
import { BottomNav } from '../common/BottomNav';
import { InsertEventSheet } from '../common/InsertEventSheet';
import { EventFormat } from '../common/EventFormat';
import { backupMessage, BackupResult } from '../common/Backup';
import { exportEvents, ExchangeFormat, importEvents, ImportOutcome } from '../common/Exchange';
import { vibrateTap } from '../common/Haptics';
import { EventStore } from '../model/EventStore';
import { SettingsStore } from '../model/SettingsStore';
import { SwitchDef } from '../components/settings/SettingsDefs';
import { SettingsSectionHeader, SettingsSwitchRow, SettingsTextRow } from '../components/settings/SettingsParts';
import { ExperimentalSwitches } from '../components/experimental/ExperimentalDefs';
import { ExperimentalHeader } from '../components/experimental/ExperimentalHeader';

const TAG = 'Experimental';
const GITHUB_URL = 'https://github.com/m-i-n-a-r/birday';
const TRANSLATE_URL = 'https://crowdin.com/project/birday';

@ComponentV2
export struct ExperimentalPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local open: string = '';
  @Local version: string = '';
  @Local confirmShown: boolean = false;
  @Local snackShown: boolean = false;
  @Local sheetShown: boolean = false;
  private busy: boolean = false;
  private store: SettingsStore = SettingsStore.getInstance();
  private sw: ExperimentalSwitches = new ExperimentalSwitches();

  aboutToAppear(): void {
    this.sw.all().forEach((d: SwitchDef) => {
      d.on = this.store.getFlag(d.key);
    });
    this.loadVersion();
  }

  private async loadVersion(): Promise<void> {
    try {
      const info = await bundleManager.getBundleInfoForSelf(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
      this.version = `v${info.versionName} (${info.versionCode})`;
    } catch (e) {
      hilog.error(0x0001, TAG, 'version not read: %{public}s', JSON.stringify(e));
    }
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private async onSwitch(def: SwitchDef, value: boolean): Promise<void> {
    vibrateTap();
    def.on = value;
    try {
      await this.store.setFlag(def.key, value);
    } catch (e) {
      hilog.error(0x0001, TAG, 'switch not saved: %{public}s', JSON.stringify(e));
      def.on = !value;
      this.toast(EventFormat.str('save_failed'));
    }
  }

  private async openLink(uri: string): Promise<void> {
    try {
      const want: Want = { action: 'ohos.want.action.viewData', uri: uri };
      await (this.getUIContext().getHostContext() as common.UIAbilityContext).startAbility(want);
    } catch (e) {
      hilog.warn(0x0001, TAG, 'link not opened: %{public}s', JSON.stringify(e));
      this.toast(EventFormat.str('experimental_link_failed'));
    }
  }

  private async runExchange(format: ExchangeFormat, exporting: boolean): Promise<void> {
    const ctx = this.getUIContext().getHostContext();
    if (this.busy || ctx === undefined) {
      return;
    }
    this.busy = true;
    try {
      let result: BackupResult;
      if (exporting) {
        result = await exportEvents(ctx as common.Context, format);
      } else {
        const outcome: ImportOutcome = await importEvents(ctx as common.Context, format);
        result = outcome.result;
      }
      const name = backupMessage(result, exporting);
      if (name !== '') {
        this.toast(EventFormat.str(name));
      }
    } catch (e) {
      hilog.error(0x0001, TAG, 'exchange failed: %{public}s', JSON.stringify(e));
      this.toast(EventFormat.str(exporting ? 'birday_export_failure' : 'birday_import_failure'));
    }
    this.busy = false;
  }

  private async deleteAll(): Promise<void> {
    this.confirmShown = false;
    try {
      await EventStore.getInstance().clear();
      this.snackShown = true;
      setTimeout(() => {
        this.snackShown = false;
      }, 3000);
    } catch (e) {
      hilog.error(0x0001, TAG, 'events not deleted: %{public}s', JSON.stringify(e));
      this.toast(EventFormat.str('load_failed'));
    }
  }

  @Builder
  behaviorRows() {
    SettingsSwitchRow({
      def: this.sw.daysMilestones,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.daysMilestones, isOn);
      }
    })
    SettingsSwitchRow({
      def: this.sw.unbirthdays,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.unbirthdays, isOn);
      }
    })
    SettingsSwitchRow({
      def: this.sw.alphabetical,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.alphabetical, isOn);
      }
    })
    SettingsSwitchRow({
      def: this.sw.contactsFullName,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.contactsFullName, isOn);
      }
    })
  }

  @Builder
  dataRows() {
    SettingsSwitchRow({
      def: this.sw.replaceOnConflict,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.replaceOnConflict, isOn);
      }
    })
    SettingsTextRow({
      title: $r('app.string.import_csv_title'),
      description: $r('app.string.import_csv_description'),
      eid: 'exp_import_csv',
      onTap: () => {
        this.runExchange(ExchangeFormat.CSV, false);
      }
    })
    SettingsTextRow({
      title: $r('app.string.export_csv_title'),
      description: $r('app.string.export_csv_description'),
      eid: 'exp_export_csv',
      onTap: () => {
        this.runExchange(ExchangeFormat.CSV, true);
      }
    })
    SettingsTextRow({
      title: $r('app.string.import_json_title'),
      description: $r('app.string.import_json_description'),
      eid: 'exp_import_json',
      onTap: () => {
        this.runExchange(ExchangeFormat.JSON, false);
      }
    })
    SettingsTextRow({
      title: $r('app.string.export_json_title'),
      description: $r('app.string.export_json_description'),
      eid: 'exp_export_json',
      onTap: () => {
        this.runExchange(ExchangeFormat.JSON, true);
      }
    })
  }

  @Builder
  extraRows() {
    SettingsTextRow({
      title: $r('app.string.delete_db_title'),
      description: $r('app.string.delete_db_description'),
      eid: 'exp_delete_all',
      onTap: () => {
        this.confirmShown = true;
      }
    })
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          Scroll() {
            Column() {
              ExperimentalHeader({
                version: this.version,
                onGithub: () => {
                  this.openLink(GITHUB_URL);
                },
                onTranslate: () => {
                  this.openLink(TRANSLATE_URL);
                }
              })
              SettingsSectionHeader({
                symbol: Icons.tune,
                title: $r('app.string.app_behavior'),
                eid: 'exp_sec_behavior',
                isOpen: this.open === 'behavior',
                onTap: () => {
                  this.open = 'behavior';
                }
              })
              if (this.open === 'behavior') {
                this.behaviorRows()
              }
              SettingsSectionHeader({
                symbol: Icons.upload,
                title: $r('app.string.import_export'),
                eid: 'exp_sec_data',
                isOpen: this.open === 'data',
                onTap: () => {
                  this.open = 'data';
                }
              })
              if (this.open === 'data') {
                this.dataRows()
              }
              SettingsSectionHeader({
                symbol: Icons.warning,
                title: $r('app.string.troubleshoot'),
                eid: 'exp_sec_extra',
                isOpen: this.open === 'extra',
                onTap: () => {
                  this.open = 'extra';
                }
              })
              if (this.open === 'extra') {
                this.extraRows()
              }
            }
            .width('100%')
          }
          .align(Alignment.Top)
          .scrollBar(BarState.Off)
          .layoutWeight(1)
          .width('100%')

          BottomNav({
            current: 'settings',
            onHome: () => {
              this.pathStack.clear();
            },
            onFavorites: () => {
              this.pathStack.clear();
              this.pathStack.pushPathByName('Favorites', '', false);
            },
            onSettings: () => {
              this.pathStack.pop();
            },
            onAdd: () => {
              this.sheetShown = true;
            }
          })
        }
        .width('100%')
        .height('100%')
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])

        if (this.snackShown) {
          Snackbar({
            message: $r('app.string.delete_db_done'),
            actionLabel: '',
            eid: 'snackbar',
            messageId: 'snackbar_text',
            actionId: 'snackbar_action',
            onAction: () => {
              this.snackShown = false;
            }
          })
        }
        ConfirmDialog({
          shown: this.confirmShown,
          title: $r('app.string.delete_db_dialog_title'),
          message: $r('app.string.delete_db_dialog_description'),
          destructive: true,
          onConfirm: () => {
            this.deleteAll();
          },
          onCancel: () => {
            this.confirmShown = false;
          }
        })
        InsertEventSheet({
          shown: this.sheetShown,
          editing: null,
          onClose: () => {
            this.sheetShown = false;
          },
          onSaved: () => {
            this.sheetShown = false;
          }
        })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .id('page_Experimental')
  }
}
