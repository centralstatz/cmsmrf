<div class="cms-hero">
<div class="cms-hero-copy">
<p class="cms-eyebrow">Healthcare price transparency</p>
<h1>cmsmrf</h1>
<p class="cms-hero-statement">From machine-readable files to usable healthcare data.</p>
<p class="cms-hero-detail">Inspect, extract, and explore CMS Hospital Price Transparency JSON disclosures using R and DuckDB.</p>
<div class="cms-actions">
<a class="cms-button cms-button-primary" href="articles/cmsmrf.html">Get started</a>
<a class="cms-button cms-button-secondary" href="articles/aspirus.html">Explore real-world data</a>
</div>
</div>
<div class="cms-hero-art">
<img src="logo.svg" width="240" height="277" alt="cmsmrf hex logo: a medical cross with a dollar motif" />
</div>
</div>

<div class="cms-home-section cms-workflow">
<p class="cms-section-label">A practical path through published data</p>
<h2>Inspect → Extract → Explore</h2>
<p class="cms-section-intro">Hospital machine-readable files can be large and deeply nested. <code>cmsmrf</code> preserves their disclosed records and relationships in a database you can query with familiar tools.</p>
<div class="cms-steps">
<div class="cms-step"><span class="cms-step-number">01</span><h3>Inspect</h3><p>Understand a source file, its declared version, and its contents before extraction.</p></div>
<div class="cms-step"><span class="cms-step-number">02</span><h3>Extract</h3><p>Transform supported hospital JSON into a persistent relational DuckDB database.</p></div>
<div class="cms-step"><span class="cms-step-number">03</span><h3>Explore</h3><p>Query source records, processing outcomes, and pricing context in R or SQL.</p></div>
</div>
<div class="cms-flow" aria-label="Published HPT JSON files become a relational DuckDB database for user-defined analysis">
<span>Published HPT JSON</span><span class="cms-flow-arrow" aria-hidden="true">→</span><strong>cmsmrf</strong><span class="cms-flow-arrow" aria-hidden="true">→</span><span>Relational DuckDB</span><span class="cms-flow-arrow" aria-hidden="true">→</span><span>Your analysis</span>
</div>
</div>

<div class="cms-home-section cms-resources">
<p class="cms-section-label">Find your next step</p>
<h2>Documentation for every stage</h2>
<div class="cms-resource-grid">
<a class="cms-resource" href="articles/cmsmrf.html"><span class="cms-resource-kicker">Start here</span><h3>Getting Started</h3><p>Run the complete workflow with small, fictional files included in the package.</p><span class="cms-resource-more">Read the guide →</span></a>
<a class="cms-resource" href="articles/data-model.html"><span class="cms-resource-kicker">Understand the output</span><h3>Data Model</h3><p>Look up relation grains, columns, keys, source mappings, and interpretation limits.</p><span class="cms-resource-more">Explore the model →</span></a>
<a class="cms-resource" href="articles/aspirus.html"><span class="cms-resource-kicker">See real data</span><h3>Aspirus Tutorial</h3><p>Follow an applied exploration of three published hospital disclosures.</p><span class="cms-resource-more">Read the article →</span></a>
<a class="cms-resource" href="reference/index.html"><span class="cms-resource-kicker">Use the interface</span><h3>Function Reference</h3><p>Find the four public functions for reference, examples, inspection, and extraction.</p><span class="cms-resource-more">Browse functions →</span></a>
</div>
</div>

<div class="cms-home-section cms-start">
<div>
<p class="cms-section-label">Version 0.0.1 available</p>
<h2>Install from GitHub</h2>
<p>Install the <a href="https://github.com/centralstatz/cmsmrf/releases/tag/v0.0.1">stable v0.0.1 GitHub release</a>:</p>
<pre><code class="language-r"># install.packages("remotes")
remotes::install_github("centralstatz/cmsmrf", ref = "v0.0.1")</code></pre>
<p>For the current development version, use <code>remotes::install_github("centralstatz/cmsmrf")</code>.</p>
<p>Then try <code>cmsmrf::mrf_example()</code> to find the bundled teaching files, or open the <a href="articles/cmsmrf.html">Getting Started guide</a>.</p>
</div>
<div class="cms-scope">
<h3>Supported today</h3>
<p>CMS Hospital Price Transparency <strong>JSON schema V3.0.0</strong>, informed by the pinned CMS data dictionary v3.0. Extracted records and processing information are stored in a persistent DuckDB database.</p>
<p>The package supports data access and interpretation. It does not certify CMS compliance, normalize prices across services, or estimate a patient bill.</p>
<a href="articles/data-model.html">Read the documented scope and model →</a>
</div>
</div>
