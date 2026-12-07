using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net.Http;
using System.Net.Http.Headers;
using System.Text.Json;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using WindowsFormsAero.TaskDialog;
using TaskDialog = WindowsFormsAero.TaskDialog.TaskDialog;

namespace OnTopReplica.Update {

    /// <summary>
    /// Handles update checking and information display.
    /// </summary>
    class UpdateManager {

        /// <summary>
        /// Constructs a new update manager with an attached form.
        /// </summary>
        /// <param name="attachedForm">Form through which all GUI calls are made. Closing this form should terminate the application.</param>
        public UpdateManager(Form attachedForm) {
            if (attachedForm == null)
                throw new ArgumentNullException();

            AttachedForm = attachedForm;
        }

        /// <summary>
        /// Gets or sets the attached form (through which all GUI calls are made).
        /// </summary>
        protected Form AttachedForm { get; private set; }

        #region Checking

        /// <summary>
        /// Gets the latest update information available.
        /// </summary>
        public UpdateInformation LastInformation { get; private set; }

        private static readonly HttpClient _httpClient = CreateHttpClient();

        private static HttpClient CreateHttpClient() {
            var client = new HttpClient {
                Timeout = TimeSpan.FromSeconds(15)
            };
            //GitHub's API rejects requests without a User-Agent
            client.DefaultRequestHeaders.UserAgent.Add(new ProductInfoHeaderValue("OnTopReplica", Application.ProductVersion.Split('+')[0]));
            client.DefaultRequestHeaders.Accept.Add(new MediaTypeWithQualityHeaderValue("application/vnd.github+json"));
            client.DefaultRequestHeaders.CacheControl = new CacheControlHeaderValue { NoCache = true };
            return client;
        }

        private CancellationTokenSource _checkCancellation;

        /// <summary>
        /// Checks for update asynchronously (via the GitHub releases API), updating update information.
        /// When check is completed, raises update events (on a background thread).
        /// </summary>
        public void CheckForUpdate() {
            _checkCancellation?.Cancel();
            var cts = new CancellationTokenSource();
            _checkCancellation = cts;

            Task.Run(() => CheckForUpdateCore(cts.Token));
        }

        private async Task CheckForUpdateCore(CancellationToken token) {
            try {
                using (var response = await _httpClient.GetAsync(AppStrings.UpdateFeed, token).ConfigureAwait(false)) {
                    response.EnsureSuccessStatusCode();

                    using (var stream = await response.Content.ReadAsStreamAsync(token).ConfigureAwait(false)) {
                        LastInformation = await ParseUpdateCheckResponse(stream, token).ConfigureAwait(false);
                    }
                }

                OnUpdateCheckSuccess(LastInformation);
            }
            catch (OperationCanceledException) when (token.IsCancellationRequested) {
                //Superseded by a newer check
            }
            catch (Exception ex) {
                OnUpdateCheckError(ex);
            }
        }

        private static readonly Regex _versionExtractor = new Regex(@"^v?(?<version>[0-9]+(\.[0-9]+){1,3})", RegexOptions.Compiled | RegexOptions.IgnoreCase);

        /// <summary>
        /// Parses a GitHub "latest release" API response.
        /// </summary>
        private static async Task<UpdateInformation> ParseUpdateCheckResponse(Stream stream, CancellationToken token) {
            using (var json = await JsonDocument.ParseAsync(stream, cancellationToken: token).ConfigureAwait(false)) {
                var root = json.RootElement;

                string tag = root.GetProperty("tag_name").GetString() ?? string.Empty;
                var match = _versionExtractor.Match(tag);
                if (!match.Success)
                    throw new FormatException(string.Format("Unable to parse version from release tag '{0}'", tag));

                var version = new Version(match.Groups["version"].Value);
                if (version.Build < 0)
                    version = new Version(version.Major, version.Minor, 0);

                string link = root.TryGetProperty("html_url", out var htmlUrl) ? htmlUrl.GetString() : AppStrings.ApplicationWebsite;

                DateTime published = DateTime.MinValue;
                if (root.TryGetProperty("published_at", out var publishedAt) && publishedAt.ValueKind == JsonValueKind.String) {
                    publishedAt.TryGetDateTime(out published);
                }

                return new UpdateInformation(version, link, published);
            }
        }

        #endregion

        #region Eventing

        public event EventHandler<UpdateCheckCompletedEventArgs> UpdateCheckCompleted;

        protected virtual void OnUpdateCheckError(Exception ex) {
            var evt = UpdateCheckCompleted;
            if (evt != null) {
                evt(this, new UpdateCheckCompletedEventArgs {
                    Success = false,
                    Error = ex
                });
            }
        }

        protected virtual void OnUpdateCheckSuccess(UpdateInformation information) {
            var evt = UpdateCheckCompleted;
            if (evt != null) {
                evt(this, new UpdateCheckCompletedEventArgs {
                    Success = true,
                    Information = information
                });
            }
        }

        #endregion

        #region Updating

        /// <summary>
        /// Asks confirmation for an update and installs the update (if available).
        /// </summary>
        public void ConfirmAndInstall() {
            if (LastInformation == null || !LastInformation.IsNewVersionAvailable)
                return;

            AttachedForm.SafeInvoke(new Action(ConfirmAndInstallCore));
        }

        /// <summary>
        /// Core delegate that asks for update confirmation and installs. Must be called from GUI thread.
        /// </summary>
        private void ConfirmAndInstallCore() {
            var updateDialog = new TaskDialog {
                Title = Strings.UpdateTitle,
                Instruction = string.Format(Strings.UpdateAvailableInstruction, LastInformation.LatestVersion),
                Content = Strings.UpdateAvailableContent,
                CustomButtons = new CustomButton[] {
                    new CustomButton(CommonButtonResult.OK, string.Format(Strings.UpdateAvailableCommandOk, LastInformation.LatestVersion)),
                    new CustomButton(CommonButtonResult.Cancel, Strings.UpdateAvailableCommandCancel)
                },
                UseCommandLinks = true,
                CommonIcon = CommonIcon.Information,
                ExpandedInformation = string.Format(Strings.UpdateAvailableExpanded, LastInformation.CurrentVersion, LastInformation.LatestVersion),
            };
            if (updateDialog.Show(AttachedForm).CommonButton == CommonButtonResult.OK) {
                Shell.Execute(LastInformation.DownloadPage);
            }
        }

        /// <summary>
        /// Displays some information about the current installation and available updates.
        /// </summary>
        public void DisplayInfo() {
            AttachedForm.SafeInvoke(new Action(DisplayInfoCore));
        }

        /// <summary>
        /// Displays info. Called from GUI thread.
        /// </summary>
        private void DisplayInfoCore() {
            //No updates, but need to inform the user
            var dlg = new TaskDialog {
                Title = Strings.UpdateTitle,
                Instruction = Strings.UpdateInfoInstruction,
                Content = Strings.UpdateInfoContent,
                EnableHyperlinks = true,
                CommonButtons = CommonButton.Close,
                AllowDialogCancellation = true,
                CommonIcon = CommonIcon.Information,
                Footer = string.Format(Strings.UpdateInfoFooter, LastInformation.LatestVersionRelease.ToLongDateString())
            };
            dlg.HyperlinkClick += delegate(object sender, HyperlinkEventArgs args) {
                Shell.Execute(AppStrings.ApplicationWebsite);
            };

            dlg.Show(AttachedForm);
        }

        #endregion

    }

}
