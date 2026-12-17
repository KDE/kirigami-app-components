// SPDX-FileCopyrightText: 2024 Carl Schwan <carl@carlschwan.eu>
// SPDX-FileCopyrightText: 2026 Marco Martin <mart@kde.org>
// SPDX-License-Identifier: LGPL-2.1-only OR LGPL-3.0-only OR LicenseRef-KDE-Accepted-LGPL

pragma ComponentBehavior: Bound

import QtQml
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.ki18n
import org.kde.kirigami as Kirigami
import org.kde.kirigami.settings.private as Private

/*!
   \qmltype SettingsView
   \inqmlmodule org.kde.kirigami.settings
   \brief Controls the views that display the configuration of an application.

   The various configuration modules can be defined by providing SettingsModule
   to the modules property.

   On desktop, this will display the modules in a list view and displaying
   the actual page next to it. On mobile, only the list of modules will be
   initially displayed.

   \qml
   import QtQuick.Controls as Controls
   import org.kde.kirigami.settings as KirigamiSettings

   Component {
       id: configuration
       KirigamiSettings.SettingsView {
            defaultModule: appearance // optional, if not specified will be the first one

            modules: [
                KirigamiSettings.SettingsModule {
                    id: appearance
                    moduleId: "appearance"
                    name: i18nc("@action:button", "Appearance")
                    icon.name: "preferences-desktop-theme-global"
                    page: Qt.createComponent("org.kde.tokodon", "AppearancePage")
                },
                KirigamiSettings.SettingsModule {
                    moduleId: "about"
                    name: i18nc("@action:button", "About Tokodon")
                    icon.name: "help-about"
                    page: Qt.createComponent("org.kde.kirigami", "AboutPage")
                    category: i18nc("@title:group", "About")
                },
                KirigamiSettings.SettingsModule {
                    moduleId: "aboutkde"
                    name: i18nc("@action:button", "About KDE")
                    icon.name: "kde"
                    page: Qt.createComponent("org.kde.kirigami.actioncollection", "AboutKDEPage")
                    category: i18nc("@title:group", "About")
                }
            ]
        }
    }

   Controls.Button {
       id: button

       icon.name: 'settings-configure-symbolic'
       text: i18nc("@action:button", "Settings")

       onClicked: root.pageStack.pushdialogLayer(configuration)
   }
   \endqml

   This will result in the following dialog on desktop:

   \image settingsdialogdesktop.png

   And the following page on mobile:

   \image settingsdialogmobile.png
 */
Kirigami.Page {
    id: root

    /*!
       \brief This property holds the title of the config view.

       \default "Settings"
     */
    title: KI18n.i18ndc("kirigami-app-components", "@title:window", "Settings")

    /*!
       \brief This property holds the list of pages for the settings.
     */
    default property list<SettingsModule> modules

    /*!
       \brief This property holds the parent window.

       This needs to be set before calling open.
     */
    readonly property Kirigami.ApplicationWindow window: Window.window as Kirigami.ApplicationWindow

    /*!
       \brief The module to open by default.
     */
    property string defaultModule

    /*!
       \brief The current selected module on desktop.
     */
    property SettingsModule currentModule: null

    /*!
       \brief The current search query the user wrote when is searching for a module
     */
    property string searchQuery

    /*!
       \brief All modules that are matching the search query
      */
    readonly property list<SettingsModule> filteredModules: configurationSearch.filteredModules

    /*!
       \brief The current config page/window depending on platform.

       Null if one currently doesn't exist.
     */
    property QtObject currentItem: null

    Kirigami.Theme.colorSet: Kirigami.Settings.isMobile ? Kirigami.Theme.Window : Kirigami.Theme.View
    Kirigami.Theme.inherit: false

    Kirigami.ColumnView.interactiveResizeEnabled: !Kirigami.Settings.isMobile
    Kirigami.ColumnView.pinned: !Kirigami.Settings.isMobile
    Kirigami.ColumnView.minimumWidth: Kirigami.Settings.isMobile ? -1 : Kirigami.Units.gridUnit * 5
    Kirigami.ColumnView.maximumWidth: Kirigami.Settings.isMobile ? -1 : Kirigami.Units.gridUnit * 15

    implicitWidth: Kirigami.Units.gridUnit * 13

    Binding {
        target: root
        property: "titleDelegate"
        value: d.searchTitleDelegate
        when: !Kirigami.Settings.isMobile
        restoreMode: Binding.RestoreBinding
    }

    function openDefaultModule(): void {
        if (Kirigami.Settings.isMobile) {
            if (!root.window || root.window.pageStack.layers.busy) {
                return;
            }
            const module = pageFactory.moduleById(root.modules, root.defaultModule);
            const page = module ? pageFactory.pageForModule(module, root) : null;
            if (page) {
                root.window.pageStack.layers.push(page);
            }
        } else {
            if (root.Kirigami.ColumnView.view) {
                root.Kirigami.ColumnView.view.columnResizeMode = Kirigami.ColumnView.DynamicColumns;
            }
            // On desktop a missing or unknown defaultModule falls back to the
            // first module; on mobile the module list is simply shown instead.
            const module = pageFactory.moduleById(root.modules, root.defaultModule) ?? root.modules[0] ?? null;
            const page = module ? pageFactory.pageForModule(module, root) : null;
            if (page && root.window.pageStack) {
                root.window.pageStack.currentIndex = 0
                root.window.pageStack.push(page);
                root.currentModule = module;
            }
        }
    }

    function openModule(module: SettingsModule): void {
        if (!module) {
            return;
        }
        if (Kirigami.Settings.isMobile) {
            const page = pageFactory.pageForModule(module, root);
            if (!page || d.pendingPage === page) {
                return;
            }
            d.pendingPage = page;
            root.window.pageStack.layers.push(page);
            Qt.callLater(() => {
                if (d.pendingPage === page) {
                    d.pendingPage = null;
                }
            });
        } else {
            if (root.currentModule === module) {
                return;
            }
            const page = pageFactory.pageForModule(module, root);
            if (!page || !root.window.pageStack) {
                return;
            }

            root.window.pageStack.pop(root);
            root.window.pageStack.push(page);

            root.currentModule = module;
        }
    }

    function acceptSearch(): void {
        configurationSearch.acceptFirstResult();
    }

    function focusResult(index: int): void {
        if (d.mainContent.item && typeof d.mainContent.focusResult === "function") {
            d.mainContent.focusResult(index);
        }
    }

    function focusSearch(): void {
        if (Kirigami.Settings.isMobile) {
            d.mainContent.focusSearchField();
        } else {
            d.searchTitleItem.forceActiveFocus();
        }
    }

    Component.onCompleted: {
        Qt.callLater(root.openDefaultModule);
    }

    Connections {
        target: root.window ? root.window.pageStack.layers : null
        enabled: Kirigami.Settings.isMobile

        function onBusyChanged(): void {
            root.openDefaultModule();
        }
    }

    KI18nContext {
        id: _tr
        translationDomain: "kirigami-app-components"
    }

    Private.PageFactory {
        id: pageFactory
    }

    Private.ConfigurationSearch {
        id: configurationSearch
        modules: root.modules
        filterText: root.searchQuery
        onResultAccepted: module => {
            root.openModule(module);
            if (!Kirigami.Settings.isMobile) {
                root.focusSearch();
            }
        }
    }

    readonly property QtObject __d: QtObject {
        id: d
        readonly property Component mobileContentComponent: Component {
            Private.ConfigMobilePage {
                controller: root
                filteredModules: root.filteredModules
                onModuleSelected: module => root.openModule(module)
            }
        }
        readonly property Component desktopContentComponent: Component {
            Private.ConfigDesktopSidebar {
                controller: root
                filteredModules: root.filteredModules
                currentModule: root.currentModule
                onModuleSelected: module => root.openModule(module)
            }
        }
        readonly property Component searchTitleDelegate: Component {
            Kirigami.SearchField {
                id: searchField
                Layout.fillWidth: true
                autoAccept: false
                onAccepted: root.acceptSearch()
                Keys.onDownPressed: root.focusResult(0)
                anchors {
                    verticalCenter: parent.verticalCenter
                    left: parent.left
                    right: parent.right
                }
                Binding {
                    target: root
                    property: "searchQuery"
                    value: searchField.text
                }
                Binding {
                    target: d
                    property: "searchTitleItem"
                    value: searchField.text
                }
            }
        }
        property Kirigami.SearchField searchTitleItem
        property Item pendingPage: null
        property Item mainContent: {
            let cont;
            if (Kirigami.Settings.isMobile) {
                cont =  d.mobileContentComponent.createObject(root);
            } else {
                cont =  d.desktopContentComponent.createObject(root);
            }
            root.scrollablePageData.push(cont);
            return cont;
        }
    }
}
