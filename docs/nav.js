// Renders the shared header, sidebar and footer for every page.
// Each page sets <body data-page="..."> and provides <header id="site-header">,
// <aside id="site-sidebar">, <main id="content"> and <footer id="site-footer">.

(() => {
  const current = document.body.dataset.page || "index";

  const topLinks = [
    ["Install", "index.html#install"],
    ["Configuration", "configuration.html"],
    ["CLI", "cli.html"],
    ["Options", "options.html"],
  ];

  const groups = [
    ["Getting started", [
      ["Overview", "index.html"],
      ["Requirements", "index.html#requirements"],
      ["Install", "index.html#install"],
      ["First login", "index.html#first-login"],
    ]],
    ["Using nixmux", [
      ["Commands", "cli.html"],
      ["Home and binds", "cli.html#bind-mounts"],
    ]],
    ["Configuration", [
      ["Configuration", "configuration.html"],
      ["Using the config", "configuration.html#usage"],
      ["Options reference", "options.html"],
      ["Home Manager", "home-manager.html"],
      ["Flakes", "flakes.html"],
    ]],
    ["Advanced", [
      ["How it works", "internals.html#how-it-works"],
      ["Updating", "internals.html#updating"],
      ["Limitations", "internals.html#limitations"],
      ["Troubleshooting", "troubleshooting.html"],
    ]],
  ];

  const link = ([label, href]) => {
    const active = href === `${current}.html` ? ' class="active"' : "";
    return `<a href="${href}"${active}>${label}</a>`;
  };

  const skip = document.createElement("a");
  skip.className = "skip-link";
  skip.href = "#content";
  skip.textContent = "Skip to content";
  document.body.prepend(skip);

  const header = document.getElementById("site-header");
  header.className = "site-header";
  header.innerHTML = `
    <a class="brand" href="index.html">
      <img src="nixmux.png" alt="" width="36" height="36">
      <span>nixmux</span>
    </a>
    <nav class="top-nav" aria-label="Main">
      ${topLinks.map(link).join("\n      ")}
      <a class="nav-cta" href="https://github.com/Anon4You/nixmux">GitHub</a>
    </nav>`;

  const sidebar = document.getElementById("site-sidebar");
  sidebar.className = "sidebar";
  sidebar.setAttribute("aria-label", "Contents");
  sidebar.innerHTML =
    '<p class="sidebar-title">Documentation</p>' +
    groups.map(
      ([title, links]) => `
      <p class="sidebar-group">${title}</p>
      <nav>${links.map(link).join("")}</nav>`
    ).join("");

  const footer = document.getElementById("site-footer");
  footer.className = "site-footer";
  footer.innerHTML =
    '<p>Built for <a href="https://termux.dev">Termux</a>. Maintained by ' +
    '<a href="https://github.com/Anon4You">Anon4You</a>.</p>';
})();
