import React from 'react';
import { createRoot } from 'react-dom/client';

const places = [
    { name: 'Misty Hills', detail: 'Nature · Scenic walks', image: 'https://images.unsplash.com/photo-1448375240586-882707db888b?w=600&q=80' },
    { name: 'Village Life', detail: 'Culture · Local stories', image: 'https://images.unsplash.com/photo-1510798831971-661eb04b3739?w=600&q=80' },
];

function App() {
    return <div className="page">
        <header className="hero">
            <div className="top"><div className="setu-brand setu-brand--inverse"><img className="setu-brand__icon" src="/setu-icon.svg" width="40" height="40" alt=""/><span className="setu-brand__copy"><span className="setu-brand__name">SETU</span><span className="setu-brand__subtitle">Sustainable Experiences and Tourism Uniting Communities</span><span className="setu-brand__tagline">Connecting travellers, heritage and local enterprises.</span></span></div><div className="menu" aria-label="Menu">☰</div></div>
            <div className="hero-bottom"><div><div className="eyebrow">Find your quiet escape</div><h1>Discover the<br/>beauty of<br/>village life.</h1><p>Slow down, breathe deeper, and explore places with stories worth sharing.</p></div><div className="badge">↗ Explore</div></div>
        </header>
        <main>
            <div className="section-head"><div><div className="eyebrow" style={{color:'#739265'}}>Explore nearby</div><h2>Places to wander</h2></div><a href="#places">View all →</a></div>
            <p className="intro">A little fresh air, a little local charm, and a lot to remember.</p>
            <div className="cards" id="places">{places.map(place => <article className="card" key={place.name}><img src={place.image} alt={place.name}/><div className="card-body"><h3>{place.name}</h3><p>{place.detail}</p></div></article>)}</div>
            <div className="note"><div className="note-icon">🌿</div><div><strong>Travel with a lighter footprint</strong><p>Every visit is a chance to support local communities and care for nature.</p></div></div>
        </main>
        <nav className="nav" aria-label="Primary"><div className="nav-item active"><span>⌂</span>Home</div><div className="nav-item"><span>◇</span>Explore</div><div className="nav-item"><span>♡</span>Saved</div><div className="nav-item"><span>☻</span>Profile</div></nav>
    </div>;
}

createRoot(document.getElementById('app')).render(<App />);
