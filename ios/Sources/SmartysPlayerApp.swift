import SwiftUI

@main
struct SmartysPlayerApp: App {
    @StateObject private var app = AppState()
    @StateObject private var downloads = DownloadsStore()
    @StateObject private var channelPrefs = ChannelPrefs()
    @StateObject private var resume = ResumeStore()
    @StateObject private var parental = ParentalControl()
    @StateObject private var tmdb = TmdbService()
    @StateObject private var epg = XmltvEpg()
    @StateObject private var profiles = ProfileStore()
    @StateObject private var recorder = Recorder()
    @StateObject private var erinnerungen = ErinnerungenStore()
    @StateObject private var ratings = RatingsService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(app)
                .environmentObject(downloads)
                .environmentObject(channelPrefs)
                .environmentObject(resume)
                .environmentObject(parental)
                .environmentObject(tmdb)
                .environmentObject(epg)
                .environmentObject(profiles)
                .environmentObject(recorder)
                .environmentObject(erinnerungen)
                .environmentObject(ratings)
        }
    }
}
