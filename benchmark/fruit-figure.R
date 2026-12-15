# Render the three controls on a shared radial scale, using the installed packages.
source("benchmark/fruit-check.R")
source("skills/ggtree-extra-multiomics/scripts/bands.R")
library(grid)
args <- commandArgs(TRUE)
out <- if (length(args)) args[1] else "evidence/fruit-comparison.png"
dir.create(dirname(out),showWarnings=FALSE,recursive=TRUE)

# Change only the mark styling. Reuse the actual objects in the first two plots.
styled <- function() {
  list(tiles=geom_fruit(data=dat,geom=geom_tile,mapping=aes(x=track,y=tip,fill=value),
                       colour="white",linewidth=0.35,width=.31),
       marks=geom_fruit(data=dat[6:1,],geom=geom_point,mapping=aes(x=track,y=tip),
                       shape=21,size=2.4,stroke=0.65,colour="#75320F",fill="#FFA947"))
}
layers <- styled()
plots <- list(overlay(layers),separate(layers),separate(styled()))
titles <- c("Overlay requested","Separate · reused layers","Separate · fresh layers")
intent <- c("overlay","separate","separate")
ragg::agg_png(out,width=12,height=4.7,units="in",res=150,background="white")
grid.newpage()
label <- function(txt,x,y,size,colour="#193449",face="plain")
  grid.text(txt,x=x,y=y,gp=gpar(col=colour,fontsize=size,fontface=face))
for (i in seq_along(plots)) {
  p <- plots[[i]] + scale_fill_gradient(low="#D1ECF0",high="#176288",guide="none") +
    scale_y_continuous(limits=c(.5,length(tr$tip.label)+.5),expand=c(0,0)) +
    xlim(0,4.95) + theme(plot.margin=margin(0,0,0,0))
  report <- band_report(band_input(p,intent[i],2))
  stopifnot(isTRUE(all.equal(unlist(report$first),c(result$tile_min[i],result$tile_max[i]))),
            isTRUE(all.equal(unlist(report$second),c(result$point_min[i],result$point_max[i]))),
            report$code==if (i==2 && result$same_coordinates[i]) "BAND_COLLISION" else "PASS")
  x <- (i-.5)/3
  label(titles[i],x,.93,14,face="bold")
  print(p,newpage=FALSE,vp=viewport(x=x,y=.56,width=.31,height=.68))
  label(report$code,x,.18,11,if(report$status=="ok") "#006854" else "#AD3A19","bold")
  label(paste("Point centres",paste(sprintf("%.2f",unlist(report$second)),collapse=", ")),x,.118,11)
}
label(sprintf("ggtreeExtra %s   /   ggtree %s     ·     Blue tile centres at %.2f and %.2f     ·     Only centres are checked",
              result$ggtreeExtra[1],result$ggtree[1],result$tile_min[1],result$tile_max[1]),.5,.039,10,"#4C6070")
invisible(dev.off())
